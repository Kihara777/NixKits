// nixos_apply 的**运行期**测试：加载即注册，调用即执行。
//
// 来历（2026-11-06，一次真机上的一击）：`nixos_apply` 装进系统之后第一次调用
// 直接报 `sh is not defined`——因为 `sh()` 被写在了 `executeCli` 函数体里，
// 而 `nixos_apply` 的 `execute` 在另一个作用域。`node --check` 只查语法，
// 看不到这种错；**只有真的跑一次才暴露**。
//
// 所以这组用例的判据是：apply() 之后把工具取出来，**真的调用一次 execute**，
// 任何未定义标识符都会立刻抛。
//
// 只测 stage=build 的「拒绝/通过」分支与参数校验——不真的构建（那要几分钟，
// 且会写 /run）。真正构建交给真机验收。

import assert from "node:assert/strict";
import { test } from "node:test";
import { existsSync } from "node:fs";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path, { join } from "node:path";
import net from "node:net";

import { apply } from "../lib/index.js";

/** 最小的 ctx：只提供 apply() 在注册阶段真正会碰的东西。 */
function fakeCtx() {
  const tools = new Map();
  return {
    tools: {
      register: (tool) => tools.set(tool.name, tool),
    },
    subprocess: {
      spawn: () => {
        throw new Error("fakeCtx: 本用例不该真的 spawn");
      },
    },
    std: { timer: { timeout: async () => {} } },
    systemPrompt: { section: () => {} },
    get: () => undefined,
    toolsMap: tools,
  };
}

test("apply() 注册出 nixos_apply，且它有一个 execute", () => {
  const ctx = fakeCtx();
  apply(ctx, { sudoSocketPath: "/run/fake.sock" });
  const tool = ctx.toolsMap.get("nixos_apply");
  assert.ok(tool, "nixos_apply 没被注册");
  assert.equal(typeof tool.execute, "function", "nixos_apply 没有 execute");
});

test("stage 必填：缺 stage 时不静默走 build", async () => {
  const ctx = fakeCtx();
  apply(ctx, { sudoSocketPath: "/run/fake.sock" });
  const tool = ctx.toolsMap.get("nixos_apply");
  // `stage` 在 schema 里是 required，但 execute 自己也该有兜底：
  // 没给 stage 时**不能**默默当成 build 跑一遍构建。
  await assert.rejects(
    async () => tool.execute({}, { agent: { cwd: "/tmp" } }),
    /stage/i,
  );
});

test("stage=switch 缺 justification 时拒绝（而不是先切换再报错）", async () => {
  const ctx = fakeCtx();
  apply(ctx, { sudoSocketPath: "/run/fake.sock" });
  const tool = ctx.toolsMap.get("nixos_apply");
  await assert.rejects(
    async () => tool.execute({ stage: "switch", flakeDir: "/etc/nixos" }, { agent: { cwd: "/tmp" } }),
    /justification/,
  );
});

test("未知 stage 必须被显式拒绝，不能悄悄当成 build 跑一遍", async () => {
  const ctx = fakeCtx();
  apply(ctx, { sudoSocketPath: "/run/fake.sock" });
  const tool = ctx.toolsMap.get("nixos_apply");
  await assert.rejects(
    async () => tool.execute({ stage: "bogus", flakeDir: "/nonexistent-flake" }, { agent: { cwd: "/tmp" } }),
    /stage 只接受 build 或 switch/,
  );
});

/** Fake subprocess that answers every spawn with a successful gate read. */
function switchCtx({ dshHome }) {
  const ctx = fakeCtx();
  ctx.get = (name) => (name === "dshHomePath" ? (...parts) => path.join(dshHome, ...parts) : undefined);
  ctx.subprocess.spawn = () => ({
    done: Promise.resolve({ exitCode: 0, signal: null }),
    collected: {
      stdout: { readFrom: () => ({ text: "done 2026-12-23T00:00:00Z exit=0\n", lossy: false, spillPath: null }) },
      stderr: { readFrom: () => ({ text: "", lossy: false, spillPath: null }) },
    },
    terminate: () => {},
  });
  ctx.std.timer.timeout = () => new Promise(() => {});
  return ctx;
}

async function withSudoDaemon(response, fn) {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-sudo-"));
  const socketPath = join(dir, "sudo.sock");
  const server = net.createServer((socket) => {
    let buffer = "";
    socket.on("data", (chunk) => {
      buffer += chunk.toString("utf8");
      if (!buffer.includes("\n")) return;
      socket.end(JSON.stringify(response) + "\n");
    });
  });
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(socketPath, resolve);
  });
  try {
    await fn({ dir, socketPath });
  } finally {
    await new Promise((resolve) => server.close(resolve));
    await rm(dir, { recursive: true, force: true });
  }
}

test("stage=switch 交接成功后给普通会话写下续跑标记", async () => {
  const dshHome = await mkdtemp(join(tmpdir(), "nixos-apply-home-"));
  try {
    await withSudoDaemon({ exitCode: 0, stdout: "", stderr: "" }, async ({ socketPath }) => {
      const ctx = switchCtx({ dshHome });
      apply(ctx, { sudoSocketPath: socketPath });
      const tool = ctx.toolsMap.get("nixos_apply");
      const result = await tool.execute(
        { stage: "switch", flakeDir: "/etc/nixos", justification: "verify resume marker" },
        { agent: { id: "sess-1", session: { header: { origin: "user" }, seq: 7 } } },
      );
      assert.equal(result.detached, true);
      assert.equal(result.resumeArmed, true);
      assert.ok(result.resumeMarker);
      const marker = JSON.parse(await readFile(result.resumeMarker, "utf8"));
      assert.equal(marker.sessionId, "sess-1");
      assert.equal(marker.unit, result.unit);
      assert.equal(marker.statusFile, result.statusFile);
      assert.equal(marker.flakeDir, "/etc/nixos");
      assert.equal(marker.seq, 7);
    });
  } finally {
    await rm(dshHome, { recursive: true, force: true });
  }
});

test("stage=switch 不给 subagent 会话写续跑标记", async () => {
  const dshHome = await mkdtemp(join(tmpdir(), "nixos-apply-home-"));
  try {
    await withSudoDaemon({ exitCode: 0, stdout: "", stderr: "" }, async ({ socketPath }) => {
      const ctx = switchCtx({ dshHome });
      apply(ctx, { sudoSocketPath: socketPath });
      const tool = ctx.toolsMap.get("nixos_apply");
      const result = await tool.execute(
        { stage: "switch", flakeDir: "/etc/nixos", justification: "verify subagent skip" },
        { agent: { id: "sess-child", session: { header: { origin: "subagent" }, seq: 3 } } },
      );
      assert.equal(result.detached, true);
      assert.equal(result.resumeArmed, undefined);
      assert.equal(existsSync(join(dshHome, "nixos-shell", "apply-resume")), false);
    });
  } finally {
    await rm(dshHome, { recursive: true, force: true });
  }
});

test("stage=switch 交接失败时不写续跑标记", async () => {
  const dshHome = await mkdtemp(join(tmpdir(), "nixos-apply-home-"));
  try {
    await withSudoDaemon({ error: "polkit denied" }, async ({ socketPath }) => {
      const ctx = switchCtx({ dshHome });
      apply(ctx, { sudoSocketPath: socketPath });
      const tool = ctx.toolsMap.get("nixos_apply");
      const result = await tool.execute(
        { stage: "switch", flakeDir: "/etc/nixos", justification: "verify handoff failure" },
        { agent: { id: "sess-1", session: { header: { origin: "user" }, seq: 7 } } },
      );
      assert.equal(result.caller, "polkit denied");
      assert.equal(result.resumeArmed, undefined);
      assert.equal(existsSync(join(dshHome, "nixos-shell", "apply-resume")), false);
    });
  } finally {
    await rm(dshHome, { recursive: true, force: true });
  }
});

test("apply() 通过可选 ctx.inject 装入续跑 watcher；applyResume=false 时不装", () => {
  const calls = [];
  const ctx = fakeCtx();
  ctx.inject = (services, callback) => { calls.push(services); assert.equal(typeof callback, "function"); };
  apply(ctx, { sudoSocketPath: "/run/fake.sock" });
  assert.deepEqual(calls, [["agents", "sessions", "sessionController"]]);

  const offCtx = fakeCtx();
  offCtx.inject = (services) => { calls.push(services); };
  apply(offCtx, { sudoSocketPath: "/run/fake.sock", applyResume: false });
  assert.equal(calls.length, 1);
});

test("stage=switch 同时给其它正在运行的普通会话写对端续跑标记", async () => {
  const dshHome = await mkdtemp(join(tmpdir(), "nixos-apply-home-"));
  try {
    await withSudoDaemon({ exitCode: 0, stdout: "", stderr: "" }, async ({ socketPath }) => {
      const ctx = switchCtx({ dshHome });
      const baseGet = ctx.get;
      const agents = {
        list: () => [
          { id: "sess-1", status: "running", session: { header: { origin: "user" }, seq: 7 } },
          { id: "peer-run", status: "running", session: { header: { origin: "user" }, seq: 11 } },
          { id: "peer-idle", status: "idle", session: { header: { origin: "user" }, seq: 12 } },
          { id: "peer-sub", status: "running", session: { header: { origin: "subagent" }, seq: 13 } },
        ],
      };
      ctx.get = (name) => (name === "agents" ? agents : baseGet(name));
      apply(ctx, { sudoSocketPath: socketPath });
      const tool = ctx.toolsMap.get("nixos_apply");
      const result = await tool.execute(
        { stage: "switch", flakeDir: "/etc/nixos", justification: "verify peer markers" },
        { agent: { id: "sess-1", session: { header: { origin: "user" }, seq: 7 } } },
      );
      assert.equal(result.resumeArmed, true);
      assert.deepEqual(result.peerResumeMarkers, ["peer-run"]);
      const dir = join(dshHome, "nixos-shell", "apply-resume");
      const caller = JSON.parse(await readFile(join(dir, "sess-1.json"), "utf8"));
      assert.equal(caller.resumeKind, "caller");
      const peer = JSON.parse(await readFile(join(dir, "peer-run.json"), "utf8"));
      assert.equal(peer.resumeKind, "peer");
      assert.equal(peer.callerSessionId, "sess-1");
      assert.equal(peer.seq, 11);
      assert.equal(peer.unit, result.unit);
      assert.equal(peer.statusFile, result.statusFile);
      assert.equal(peer.flakeDir, "/etc/nixos");
      assert.equal(existsSync(join(dir, "peer-idle.json")), false);
      assert.equal(existsSync(join(dir, "peer-sub.json")), false);
    });
  } finally {
    await rm(dshHome, { recursive: true, force: true });
  }
});

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

test("stage=switch 后重启前窗口内新进入 running 的会话会补写 peer 标记", async () => {
  const dshHome = await mkdtemp(join(tmpdir(), "nixos-apply-home-"));
  try {
    await withSudoDaemon({ exitCode: 0, stdout: "", stderr: "" }, async ({ socketPath }) => {
      const ctx = switchCtx({ dshHome });
      const baseGet = ctx.get;
      const running = [{ id: "sess-1", status: "running", session: { header: { origin: "user" }, seq: 7 } }];
      ctx.get = (name) => (name === "agents" ? { list: () => running } : baseGet(name));
      apply(ctx, { sudoSocketPath: socketPath, applyResumePeerSyncMs: 25, applyResumePeerSyncWindowMs: 500 });
      const tool = ctx.toolsMap.get("nixos_apply");
      const result = await tool.execute(
        { stage: "switch", flakeDir: "/etc/nixos", justification: "verify late peer sync" },
        { agent: { id: "sess-1", session: { header: { origin: "user" }, seq: 7 } } },
      );
      assert.equal(result.peerResumeMarkers, undefined, "switch 当时还没有 peer，不应返回 peerResumeMarkers");
      const dir = join(dshHome, "nixos-shell", "apply-resume");
      // 模拟切换会话在 switch 之后（重启之前）才开始新回合：旧实现在这一刻没有标记。
      running.push({ id: "peer-late", status: "running", session: { header: { origin: "user" }, seq: 21 } });
      let peerLate = null;
      for (let i = 0; i < 25 && peerLate === null; i += 1) {
        if (existsSync(join(dir, "peer-late.json"))) {
          peerLate = JSON.parse(await readFile(join(dir, "peer-late.json"), "utf8"));
        } else {
          await wait(20);
        }
      }
      assert.ok(peerLate, "peer-late 标记没有被窗口内补写");
      assert.equal(peerLate.resumeKind, "peer");
      assert.equal(peerLate.callerSessionId, "sess-1");
      assert.equal(peerLate.seq, 21);
      // 同一个后加入的会话继续推进（seq 变大）时，marker.seq 也会刷新。
      running[1] = { id: "peer-late", status: "running", session: { header: { origin: "user" }, seq: 25 } };
      let refreshed = null;
      for (let i = 0; i < 25 && refreshed === null; i += 1) {
        const current = JSON.parse(await readFile(join(dir, "peer-late.json"), "utf8"));
        if (current.seq === 25) refreshed = current;
        else await wait(20);
      }
      assert.equal(refreshed?.seq, 25, "窗口内同一会话的 marker.seq 没有跟到最新");
      // 窗口过期后新进入运行的会话不再补写（不会无限期写盘/乱认领之后的会话）。
      await wait(550);
      running.push({ id: "peer-after-window", status: "running", session: { header: { origin: "user" }, seq: 30 } });
      await wait(150);
      assert.equal(existsSync(join(dir, "peer-after-window.json")), false);
    });
  } finally {
    await rm(dshHome, { recursive: true, force: true });
  }
});

test("nixos_shell 的 sudo systemctl restart dsh 也写续跑标记（2026-12-31）", async () => {
  const dshHome = await mkdtemp(join(tmpdir(), "nixos-shell-restart-"));
  try {
    await withSudoDaemon({ exitCode: 0, stdout: "", stderr: "" }, async ({ socketPath }) => {
      const ctx = switchCtx({ dshHome });
      apply(ctx, { sudoSocketPath: socketPath });
      const tool = ctx.toolsMap.get("nixos_shell");
      const result = await tool.execute(
        { command: "systemctl restart dsh", sudo: true, justification: "restart dsh to load the updated plugin" },
        { agent: { id: "sess-1", session: { header: { origin: "user" }, seq: 7 }, cwd: "/tmp" } },
      );
      assert.equal(result.detached, true);
      assert.equal(result.resumeArmed, true);
      const marker = JSON.parse(await readFile(join(dshHome, "nixos-shell", "apply-resume", "sess-1.json"), "utf8"));
      assert.equal(marker.cause, "shell-restart");
      assert.equal(marker.unit, result.detachedUnit);
      assert.equal(marker.resumeKind, "caller");
      assert.equal(marker.seq, 7);
    });
  } finally {
    await rm(dshHome, { recursive: true, force: true });
  }
});
