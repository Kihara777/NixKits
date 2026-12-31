// nixos_apply 的「重启后续跑」判据：标记读写、最后回合中断判定、
// 只在需要时发送继续消息、以及什么时候保留/丢弃标记。
//
// 这些用例只 import lib/apply-resume.js（无 DSH 依赖），所以能在任何
// Node 环境跑；真实引擎的接入由 tests/nixos-apply.test.mjs 的 switch 用例覆盖。

import assert from "node:assert/strict";
import { test } from "node:test";
import { existsSync } from "node:fs";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";

import {
  armResumeAfterShellRestart,
  buildApplyContinuationText,
  buildPeerContinuationText,
  collectPeerResumeTargets,
  latestTurnState,
  listApplyMarkers,
  markerFileName,
  removeApplyMarker,
  resolveResumeDir,
  resumeApplyMarkers,
  writeApplyMarker,
} from "../lib/apply-resume.js";

function fakeServices({ status = "idle", events = [], resolveError, getAgent = () => undefined } = {}) {
  const calls = { followup: [], flush: 0, resolve: [], withoutInitiator: 0 };
  const session = { seq: events.length, readEvents: async () => events };
  const agent = {
    id: "sess-1",
    status,
    session,
    followup: (message) => calls.followup.push(message),
  };
  const services = {
    agents: {
      get: getAgent,
      withoutInitiator: async (operation) => {
        calls.withoutInitiator += 1;
        return operation();
      },
    },
    sessions: { flush: async () => { calls.flush += 1; return true; } },
    sessionController: {
      resolveAgent: async (sessionId) => {
        calls.resolve.push(sessionId);
        if (resolveError) return { error: resolveError };
        return { agent };
      },
    },
  };
  return { agent, calls, services };
}

const makeMessage = (input) => ({ ...input, id: "m1", role: "user" });
const quietLog = { warn: () => {}, info: () => {} };

test("marker round-trips, lists sorted, and ignores unrelated files", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    const marker = {
      version: 1,
      sessionId: "sess-1",
      unit: "nixkits-dsh-restart-abc",
      statusFile: "/run/nixos-apply/nixkits-dsh-restart-abc.status",
      flakeDir: "/etc/nixos",
      seq: 42,
      createdAt: "2026-12-23T00:00:00.000Z",
    };
    const file = writeApplyMarker(dir, marker);
    assert.equal(file, join(dir, markerFileName("sess-1")));
    await writeFile(join(dir, "notes.txt"), "ignore me");
    const entries = listApplyMarkers(dir);
    assert.equal(entries.length, 1);
    assert.deepEqual(entries[0].marker, marker);
    removeApplyMarker(file);
    assert.deepEqual(listApplyMarkers(dir), []);
    removeApplyMarker(file); // idempotent
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("marker without sessionId is refused", () => {
  assert.throws(() => writeApplyMarker("/tmp/unused", { unit: "u" }), /sessionId/);
});

test("unreadable marker is reported and dropped", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    const file = join(dir, "broken.json");
    await writeFile(file, "{ not json");
    const entries = listApplyMarkers(dir);
    assert.equal(entries.length, 1);
    assert.ok(entries[0].error);
    const warnings = [];
    const { services } = fakeServices();
    const outcomes = await resumeApplyMarkers({
      dir,
      services,
      log: { warn: (m) => warnings.push(String(m)), info: () => {} },
      createUserMessage: makeMessage,
    });
    assert.equal(outcomes[0].outcome, "corrupt");
    assert.equal(warnings.length, 1);
    assert.deepEqual(listApplyMarkers(dir), []);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("resolveResumeDir prefers the dshHomePath context service", () => {
  const seen = [];
  const ctx = { get: (name) => (name === "dshHomePath" ? (...parts) => { seen.push(parts); return "/tmp/home/" + parts.join("/"); } : undefined) };
  assert.equal(resolveResumeDir(ctx, {}, "/ignored"), "/tmp/home/nixos-shell/apply-resume");
  assert.deepEqual(seen[0], ["nixos-shell", "apply-resume"]);
  assert.equal(resolveResumeDir({ get: () => undefined }, { DSH_HOME: "/tmp/explicit" }, "/ignored"), "/tmp/explicit/nixos-shell/apply-resume");
  assert.equal(resolveResumeDir({ get: () => undefined }, {}, "/home/someone"), "/home/someone/.dsh/nixos-shell/apply-resume");
});

test("latestTurnState treats open, interrupted, and disposed-aborted turns as interrupted", () => {
  assert.equal(latestTurnState([]).latestTurnInterrupted, false);
  assert.equal(latestTurnState([{ type: "turn/start", seq: 1 }]).latestTurnInterrupted, true);
  assert.equal(latestTurnState([
    { type: "turn/start", seq: 1 },
    { type: "turn/end", seq: 2, data: { reason: { kind: "completed" } } },
  ]).latestTurnInterrupted, false);
  assert.equal(latestTurnState([
    { type: "turn/start", seq: 1 },
    { type: "turn/end", seq: 2, data: { reason: { kind: "interrupted" } } },
  ]).latestTurnInterrupted, true);
  assert.equal(latestTurnState([
    { type: "turn/start", seq: 1 },
    { type: "turn/end", seq: 2, data: { reason: { kind: "aborted", reason: { kind: "disposed" } } } },
  ]).latestTurnInterrupted, true);
  assert.equal(latestTurnState([
    { type: "turn/start", seq: 1 },
    { type: "turn/end", seq: 2, data: { reason: { kind: "aborted", reason: { kind: "user" } } } },
  ]).latestTurnInterrupted, false);
  const state = latestTurnState([
    { type: "turn/start", seq: 5 },
    { type: "turn/end", seq: 9, data: { reason: { kind: "interrupted" } } },
  ]);
  assert.equal(state.latestTurnStartSeq, 5);
  assert.equal(state.interrupted, true);
});

test("continuation text is Chinese and names the apply unit, status file, and first checks", () => {
  const text = buildApplyContinuationText({
    unit: "nixkits-dsh-restart-xyz",
    statusFile: "/run/nixos-apply/nixkits-dsh-restart-xyz.status",
    flakeDir: "/etc/nixos",
  });
  assert.match(text, /nixos_apply --stage switch/);
  assert.match(text, /nixkits-dsh-restart-xyz/);
  assert.match(text, /\/run\/nixos-apply\/nixkits-dsh-restart-xyz\.status/);
  assert.match(text, /apply-status/);
  assert.match(text, /generations/);
  assert.match(text, /上一轮对话被 dsh 重启打断/);
  assert.match(text, /请接着完成原来的任务，不要从头再来/);
  assert.match(text, /nixos_cli\(op="apply-status", unit="nixkits-dsh-restart-xyz"\)/);
  assert.match(text, /核对被中断的工具调用/);
});

test("interrupted marked session receives one continuation and the marker is removed", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    const marker = {
      version: 1,
      sessionId: "sess-1",
      unit: "u-1",
      statusFile: "/run/nixos-apply/u-1.status",
      flakeDir: "/etc/nixos",
      seq: 3,
    };
    writeApplyMarker(dir, marker);
    const events = [
      { type: "turn/start", seq: 1 },
      { type: "tool/call", seq: 2 },
      { type: "tool/result", seq: 3 },
    ];
    const { calls, services } = fakeServices({ events });
    const outcomes = await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    assert.deepEqual(outcomes.map((o) => o.outcome), ["drop"]);
    assert.deepEqual(calls.resolve, ["sess-1"]);
    assert.equal(calls.withoutInitiator, 1);
    assert.equal(calls.flush, 1);
    assert.equal(calls.followup.length, 1);
    assert.equal(calls.followup[0].role, "user");
    assert.equal(calls.followup[0].source.kind, "nixos-apply-resume");
    assert.match(calls.followup[0].content[0].text, /u-1/);
    assert.deepEqual(listApplyMarkers(dir), []);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("completed turn is not resumed and its marker is removed", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, { version: 1, sessionId: "sess-1", seq: 5 });
    const events = [
      { type: "turn/start", seq: 1 },
      { type: "turn/end", seq: 5, data: { reason: { kind: "completed" } } },
    ];
    const { calls, services } = fakeServices({ events });
    const outcomes = await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    assert.deepEqual(outcomes.map((o) => o.outcome), ["drop"]);
    assert.equal(calls.followup.length, 0);
    assert.equal(calls.flush, 0);
    assert.deepEqual(listApplyMarkers(dir), []);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("a turn that started after the apply call is not attributed to the marker", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, { version: 1, sessionId: "sess-1", seq: 3 });
    const events = [
      { type: "turn/start", seq: 1 },
      { type: "turn/end", seq: 2, data: { reason: { kind: "completed" } } },
      { type: "turn/start", seq: 7 }, // later turn, not the one that called nixos_apply
    ];
    const { calls, services } = fakeServices({ events });
    await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    assert.equal(calls.followup.length, 0);
    assert.deepEqual(listApplyMarkers(dir), []);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("running session is skipped without sending", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, { version: 1, sessionId: "sess-1", seq: 3 });
    const { calls, services } = fakeServices({ status: "running", events: [{ type: "turn/start", seq: 1 }] });
    await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    assert.equal(calls.followup.length, 0);
    assert.deepEqual(listApplyMarkers(dir), []);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("session/writer-held keeps the marker; not-found drops it", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, { version: 1, sessionId: "sess-1" });
    const held = fakeServices({ resolveError: { code: "session/writer-held" } });
    await resumeApplyMarkers({ dir, services: held.services, log: quietLog, createUserMessage: makeMessage });
    assert.equal(listApplyMarkers(dir).length, 1);

    const missing = fakeServices({ resolveError: { code: "session/not-found" } });
    await resumeApplyMarkers({ dir, services: missing.services, log: quietLog, createUserMessage: makeMessage });
    assert.equal(listApplyMarkers(dir).length, 0);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("disposed watcher sends nothing and keeps the marker", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, { version: 1, sessionId: "sess-1", seq: 3 });
    const { calls, services } = fakeServices({ events: [{ type: "turn/start", seq: 1 }] });
    const outcomes = await resumeApplyMarkers({
      dir,
      services,
      log: quietLog,
      delayMs: 1,
      sleep: async () => {},
      isDisposed: () => true,
      createUserMessage: makeMessage,
    });
    assert.deepEqual(outcomes, []);
    assert.equal(calls.followup.length, 0);
    assert.equal(listApplyMarkers(dir).length, 1);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("repeated scan of a consumed marker sends nothing", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, { version: 1, sessionId: "sess-1", seq: 3 });
    const { calls, services } = fakeServices({ events: [{ type: "turn/start", seq: 1 }] });
    await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    assert.equal(calls.followup.length, 1);
    assert.equal(await readFile(join(dir, markerFileName("other")), "utf8").catch(() => null), null);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("collectPeerResumeTargets selects only other running ordinary sessions", () => {
  const agents = {
    list: () => [
      { id: "sess-caller", status: "running", session: { header: { origin: "user" }, seq: 7 } },
      { id: "peer-run", status: "running", session: { header: { origin: "user" }, seq: 11 } },
      { id: "peer-idle", status: "idle", session: { header: { origin: "user" }, seq: 12 } },
      { id: "peer-sub", status: "running", session: { header: { origin: "subagent" }, seq: 13 } },
    ],
  };
  assert.deepEqual(collectPeerResumeTargets(agents, "sess-caller"), [{ sessionId: "peer-run", seq: 11 }]);
  assert.deepEqual(collectPeerResumeTargets(undefined, "sess-caller"), []);
  assert.deepEqual(collectPeerResumeTargets({ list: () => [] }, "sess-caller"), []);
});

test("peer continuation text explains the other session's restart and what to check", () => {
  const text = buildPeerContinuationText({
    unit: "nixkits-rebuild-peer1",
    statusFile: "/run/nixos-apply/nixkits-rebuild-peer1.status",
    flakeDir: "/etc/nixos",
    callerSessionId: "sess-caller",
  });
  assert.match(text, /另一个会话调用了 `nixos_apply --stage switch`/);
  assert.match(text, /sess-caller/);
  assert.match(text, /nixkits-rebuild-peer1/);
  assert.match(text, /\/run\/nixos-apply\/nixkits-rebuild-peer1\.status/);
  assert.match(text, /这不是你自己发起的切换/);
  assert.match(text, /有副作用的操作/);
  assert.match(text, /apply-status/);
  assert.match(text, /generations/);
  assert.match(text, /子代理/);
});

test("peer marker resumes with the peer-specific continuation and is removed", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-apply-resume-"));
  try {
    writeApplyMarker(dir, {
      version: 1,
      resumeKind: "peer",
      sessionId: "sess-peer",
      callerSessionId: "sess-caller",
      unit: "u-peer",
      statusFile: "/run/nixos-apply/u-peer.status",
      flakeDir: "/etc/nixos",
      seq: 3,
    });
    const events = [{ type: "turn/start", seq: 1 }, { type: "tool/call", seq: 2 }];
    const { calls, services } = fakeServices({ events });
    const outcomes = await resumeApplyMarkers({ dir, services, log: quietLog, createUserMessage: makeMessage });
    assert.deepEqual(outcomes.map((o) => o.outcome), ["drop"]);
    assert.equal(calls.followup.length, 1);
    const message = calls.followup[0];
    assert.equal(message.source.kind, "nixos-apply-resume");
    assert.match(message.content[0].text, /另一个会话调用了 `nixos_apply --stage switch`/);
    assert.match(message.content[0].text, /sess-caller/);
    assert.doesNotMatch(message.content[0].text, /你调用 `nixos_apply --stage switch`/);
    assert.deepEqual(listApplyMarkers(dir), []);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});

test("shell-restart marker 的续跑文案说 nixos_shell 而不是 nixos_apply", () => {
  const caller = buildApplyContinuationText({
    cause: "shell-restart",
    unit: "nixkits-dsh-restart-abc",
    statusFile: "/run/nixos-apply/nixkits-dsh-restart-abc.status",
  });
  assert.match(caller, /nixos_shell/);
  assert.match(caller, /nixkits-dsh-restart-abc/);
  assert.match(caller, /apply-status/);
  assert.doesNotMatch(caller, /nixos_apply --stage switch/);
  const peer = buildPeerContinuationText({
    cause: "shell-restart",
    unit: "u1",
    statusFile: "/run/nixos-apply/u1.status",
    callerSessionId: "sess-c",
  });
  assert.match(peer, /nixos_shell/);
  assert.match(peer, /sess-c/);
  assert.doesNotMatch(peer, /nixos_apply --stage switch/);
});

test("armResumeAfterShellRestart 给调用会话和 running 的普通 peer 写 marker；subagent 不写", async () => {
  const dir = await mkdtemp(join(tmpdir(), "nixos-shell-restart-"));
  try {
    const agents = {
      list: () => [
        { id: "sess-1", status: "running", session: { header: { origin: "user" }, seq: 3 } },
        { id: "peer-run", status: "running", session: { header: { origin: "user" }, seq: 9 } },
        { id: "peer-idle", status: "idle", session: { header: { origin: "user" }, seq: 10 } },
        { id: "peer-sub", status: "running", session: { header: { origin: "subagent" }, seq: 11 } },
      ],
    };
    const r = armResumeAfterShellRestart({
      dir,
      unit: "nixkits-dsh-restart-x",
      statusFile: "/run/nixos-apply/nixkits-dsh-restart-x.status",
      exec: { agent: { id: "sess-1", session: { header: { origin: "user" }, seq: 3 } } },
      agents,
      log: { warn() {} },
    });
    assert.equal(r.resumeArmed, true);
    assert.deepEqual(r.peerResumeMarkers, ["peer-run"]);
    const caller = JSON.parse(await readFile(join(dir, "sess-1.json"), "utf8"));
    assert.equal(caller.cause, "shell-restart");
    assert.equal(caller.resumeKind, "caller");
    assert.equal(caller.unit, "nixkits-dsh-restart-x");
    const peer = JSON.parse(await readFile(join(dir, "peer-run.json"), "utf8"));
    assert.equal(peer.cause, "shell-restart");
    assert.equal(peer.resumeKind, "peer");
    assert.equal(peer.callerSessionId, "sess-1");
    assert.equal(existsSync(join(dir, "peer-idle.json")), false);
    assert.equal(existsSync(join(dir, "peer-sub.json")), false);
    const sub = armResumeAfterShellRestart({
      dir, unit: "u", statusFile: "s",
      exec: { agent: { id: "s", session: { header: { origin: "subagent" } } } },
      agents,
    });
    assert.equal(sub.resumeArmed, false);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});
