/**
 * Resume-after-apply — continue a session after `nixos_apply --stage switch`
 * restarts dsh.
 *
 * `nixos_apply stage=switch` hands the activation to a detached transient unit
 * and returns at once. The activation restarts the dsh service mid-way, which
 * kills the running turn. This module
 *   1. writes a durable marker for the calling session when the handoff
 *      succeeded (one file per session under `$DSH_HOME/nixos-shell/apply-resume/`),
 *      and
 *   2. after the next Host start, resumes only that marked session when its
 *      latest turn was interrupted — the same `resolveAgent()` +
 *      `followup(createUserMessage(...))` + `sessions.flush()` sequence that
 *      `@deepseek-ai/dsh-session-auto-resume` uses, scoped to sessions that
 *      called nixos_apply instead of every running session.
 *
 * Dependency-free at import time so the unit tests run without the DSH
 * package tree; `@deepseek-ai/dsh-llm`'s `createUserMessage` is loaded
 * dynamically when a resume is actually delivered.
 */
import {
  mkdirSync,
  readFileSync,
  readdirSync,
  renameSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { homedir } from "node:os";
import path from "node:path";

/** Marker format version written into each marker file. */
export const MARKER_VERSION = 1;

/** Message source kind recorded on the continuation message. */
export const RESUME_SOURCE_KIND = "nixos-apply-resume";

/** Process-wide guard so host and preset plugin instances never double-scan. */
const WATCHER_GUARD = Symbol.for("kihara777.dsh-nixos-shell.apply-resume.watcher");

/**
 * Directory holding one marker per session that requested resume-after-apply.
 * @param ctx - plugin context, using the `dshHomePath` root service when present.
 * @param env - environment fallback (`DSH_HOME`).
 * @param home - user home fallback.
 * @returns absolute marker directory.
 */
export function resolveResumeDir(ctx, env = process.env, home = homedir()) {
  let homePath;
  try {
    homePath = typeof ctx?.get === "function" ? ctx.get("dshHomePath") : undefined;
  } catch {
    homePath = undefined;
  }
  if (typeof homePath !== "function" && typeof ctx?.dshHomePath === "function") homePath = ctx.dshHomePath;
  if (typeof homePath === "function") {
    try {
      const resolved = homePath("nixos-shell", "apply-resume");
      if (typeof resolved === "string" && resolved !== "") return resolved;
    } catch {
      // fall through to the environment default
    }
  }
  const root = typeof env?.DSH_HOME === "string" && env.DSH_HOME.trim() !== ""
    ? env.DSH_HOME.trim()
    : path.join(home, ".dsh");
  return path.join(root, "nixos-shell", "apply-resume");
}

/** Marker file name for one session identity. */
export function markerFileName(sessionId) {
  return `${encodeURIComponent(String(sessionId))}.json`;
}

/**
 * Durably write one session's marker (tmp file + rename).
 * @param dir - marker directory.
 * @param marker - marker payload; must carry a non-empty `sessionId`.
 * @returns the marker file path.
 */
export function writeApplyMarker(dir, marker) {
  if (!marker || typeof marker.sessionId !== "string" || marker.sessionId === "") {
    throw new Error("apply marker requires a non-empty sessionId");
  }
  mkdirSync(dir, { recursive: true });
  const target = path.join(dir, markerFileName(marker.sessionId));
  const tmp = `${target}.${process.pid}.${Date.now()}.tmp`;
  writeFileSync(tmp, `${JSON.stringify(marker, null, 2)}\n`, { mode: 0o600 });
  renameSync(tmp, target);
  return target;
}

/** Remove one marker file, ignoring an already absent file. */
export function removeApplyMarker(file) {
  try {
    rmSync(file, { force: true });
  } catch {
    // Removal failures leave the marker for the next start; nothing to repair here.
  }
}

/**
 * Other ordinary sessions whose running turn a Host restart would interrupt.
 * Subagent sessions are skipped (their parent decides whether to re-delegate);
 * idle sessions have no interrupted turn to continue.
 * @param agents - live agent registry (`agents.list()`), when available.
 * @param callerSessionId - session invoking `nixos_apply`.
 * @returns marker targets `{ sessionId, seq? }` for running ordinary peer sessions.
 */
export function collectPeerResumeTargets(agents, callerSessionId) {
  if (!agents || typeof agents.list !== "function") return [];
  const targets = [];
  for (const agent of agents.list()) {
    if (!agent || typeof agent !== "object") continue;
    const sessionId = agent.id;
    if (typeof sessionId !== "string" || sessionId === "" || sessionId === callerSessionId) continue;
    if (agent.status !== "running") continue;
    const header = agent.session && typeof agent.session === "object" ? agent.session.header : undefined;
    if (header && typeof header === "object" && header.origin === "subagent") continue;
    const seq = agent.session && typeof agent.session === "object" ? agent.session.seq : undefined;
    targets.push({ sessionId, ...(typeof seq === "number" ? { seq } : {}) });
  }
  return targets;
}

/**
 * Read every marker file in the directory, preserving unreadable ones as
 * explicit errors so the caller can drop them loudly.
 * @param dir - marker directory; a missing directory means no markers.
 * @returns entries sorted by file name, each `{ file, marker }` or `{ file, error }`.
 */
export function listApplyMarkers(dir) {
  let names;
  try {
    names = readdirSync(dir);
  } catch (error) {
    if (error && error.code === "ENOENT") return [];
    throw error;
  }
  const entries = [];
  for (const name of names.sort()) {
    if (!name.endsWith(".json")) continue;
    const file = path.join(dir, name);
    try {
      const value = JSON.parse(readFileSync(file, "utf8"));
      if (!value || typeof value !== "object" || Array.isArray(value)) throw new Error("marker is not an object");
      if (typeof value.sessionId !== "string" || value.sessionId === "") throw new Error("marker has no sessionId");
      entries.push({ file, marker: value });
    } catch (error) {
      entries.push({ file, error });
    }
  }
  return entries;
}

/**
 * Fold turn boundaries from a session event tail.
 * @param events - session events in log order.
 * @returns whether the latest turn is open/interrupted and where it started.
 */
export function latestTurnState(events) {
  let open = false;
  let interrupted = false;
  let latestTurnStartSeq = null;
  for (const event of Array.isArray(events) ? events : []) {
    if (!event || typeof event !== "object") continue;
    if (event.type === "turn/start") {
      open = true;
      interrupted = false;
      latestTurnStartSeq = typeof event.seq === "number" ? event.seq : null;
    } else if (event.type === "turn/end") {
      open = false;
      const reason = event.data && typeof event.data === "object" ? event.data.reason : undefined;
      interrupted = Boolean(
        reason && (reason.kind === "interrupted"
          || (reason.kind === "aborted" && reason.reason && reason.reason.kind === "disposed")),
      );
    }
  }
  return { latestTurnInterrupted: open || interrupted, interrupted, open, latestTurnStartSeq };
}

/**
 * Message injected into the resumed session. Mirrors the session-auto-resume
 * guidance and names the activation to check first.
 * @param marker - the session's apply marker.
 * @returns model-visible continuation text.
 */
export function buildApplyContinuationText(marker) {
  const unit = typeof marker?.unit === "string" && marker.unit !== "" ? marker.unit : "unknown";
  const statusFile = typeof marker?.statusFile === "string" && marker.statusFile !== ""
    ? marker.statusFile
    : "/run/nixos-apply/<unit>.status";
  const flakeDir = typeof marker?.flakeDir === "string" && marker.flakeDir !== "" ? marker.flakeDir : "/etc/nixos";
  if (marker?.cause === "shell-restart") {
    return (
      "上一轮对话被 dsh 重启打断了：你通过 `nixos_shell` 执行了一条会重启 dsh 的命令" +
      "（单元 `" + unit + "`，状态文件 `" + statusFile + "`）。" +
      "请接着完成原来的任务，不要从头再来。按顺序做：\n" +
      "1. 先读这次重启命令的结局：`nixos_cli(op=\"apply-status\", unit=\"" + unit + "\")`，状态文件最后一行是 `done … exit=0` 才算成功；" +
      "`exit` 非 0 或没有 `done` 行时，用 `nixos_cli(op=\"journal\", unit=\"" + unit + "\")` 查原因。\n" +
      "2. 核对被中断的工具调用是否已有结果或副作用（写文件、提交、请求等），再决定是否重试；只从断点接着做，不重复已完成的步骤。\n" +
      "3. 子代理或后台任务如果也被打断，不会自行回复；仍需要结果就重新委派或继续它们。"
    );
  }
  return (
    "上一轮对话被 dsh 重启打断了：你调用 `nixos_apply --stage switch` 发起的 NixOS 激活在切换过程中重启了 dsh" +
    "（单元 `" + unit + "`，状态文件 `" + statusFile + "`，flake 目录 `" + flakeDir + "`）。" +
    "请接着完成原来的任务，不要从头再来。按顺序做：\n" +
    "1. 先读激活结局：`nixos_cli(op=\"apply-status\", unit=\"" + unit + "\")`，状态文件最后一行是 `done … exit=0` 才算成功；" +
    "`exit` 非 0 或没有 `done` 行时，用 `nixos_cli(op=\"journal\", unit=\"" + unit + "\")` 查原因。\n" +
    "2. 用 `nixos_cli(op=\"generations\")` 确认新世代是当前代；失败就如实报告，不要把交接当成功。\n" +
    "3. 回顾对话，核对被中断的工具调用是否已有结果或副作用，再决定是否重试；只从断点接着做，不重复已完成的步骤。\n" +
    "4. 子代理或后台任务如果也被打断，不会自行回复；仍需要结果就重新委派或继续它们。"
  );
}

/**
 * Message injected into a peer session (one that did NOT call nixos_apply)
 * after a restart caused by another session's `nixos_apply --stage switch`.
 * It records who caused the restart and what was interrupted, and warns the
 * session to verify side effects before retrying.
 * @param marker - the peer's resume marker.
 * @returns model-visible continuation text.
 */
export function buildPeerContinuationText(marker) {
  const unit = typeof marker?.unit === "string" && marker.unit !== "" ? marker.unit : "unknown";
  const statusFile = typeof marker?.statusFile === "string" && marker.statusFile !== ""
    ? marker.statusFile
    : "/run/nixos-apply/<unit>.status";
  const flakeDir = typeof marker?.flakeDir === "string" && marker.flakeDir !== "" ? marker.flakeDir : "/etc/nixos";
  const caller = typeof marker?.callerSessionId === "string" && marker.callerSessionId !== ""
    ? `（触发它的会话：\`${marker.callerSessionId}\`）`
    : "";
  if (marker?.cause === "shell-restart") {
    return (
      "上一轮对话被 dsh 重启打断了：另一个会话" +
      caller +
      "用 `nixos_shell` 重启了 dsh（单元 `" + unit + "`，状态文件 `" + statusFile + "`）。" +
      "你的回合因此被打断——这不是你自己发起的。请核对当前状况后继续原来的任务，不要从头再来。按顺序做：\n" +
      "1. 回顾对话，确认被打断前正在做什么、哪些工具调用还没有结果；重启时正在运行的子进程、后台任务和子代理都已中断，不会自行恢复或回复。\n" +
      "2. 在重试任何有副作用的操作（写文件、提交、发请求、调用外部 API 等）前，先检查它是否已经生效；只从断点接着做。\n" +
      "3. 如果你的任务依赖这次重启的结果（插件加载、服务重启等），用 `nixos_cli(op=\"apply-status\", unit=\"" + unit + "\")` 读结局" +
      "（最后一行 `done … exit=0` 才算成功；否则用 `nixos_cli(op=\"journal\", unit=\"" + unit + "\")` 查原因）。\n" +
      "4. 子代理或后台任务如果也被打断，仍需要结果就重新委派或继续它们。"
    );
  }
  return (
    "上一轮对话被 dsh 重启打断了：另一个会话调用了 `nixos_apply --stage switch` 发起 NixOS 激活" +
    caller +
    "，激活在切换过程中重启了 dsh（单元 `" + unit + "`，状态文件 `" + statusFile + "`，flake 目录 `" + flakeDir + "`）。" +
    "你的回合因此被打断——这不是你自己发起的切换。请核对当前状况后继续原来的任务，不要从头再来。按顺序做：\n" +
    "1. 回顾对话，确认被打断前正在做什么、哪些工具调用还没有结果；重启时正在运行的子进程、后台任务和子代理都已中断，不会自行恢复或回复。\n" +
    "2. 在重试任何有副作用的操作（写文件、提交、发请求、调用外部 API 等）前，先检查它是否已经生效；只从断点接着做，不重复已完成或已生效的步骤。\n" +
    "3. 如果你的任务依赖这次 NixOS 激活的结果（新配置、服务重启、插件加载等），用 `nixos_cli(op=\"apply-status\", unit=\"" + unit + "\")` 读结局" +
    "（最后一行 `done … exit=0` 才算成功；否则用 `nixos_cli(op=\"journal\", unit=\"" + unit + "\")` 查原因），" +
    "并用 `nixos_cli(op=\"generations\")` 确认新世代；与本任务无关就不要被它带偏。\n" +
    "4. 子代理或后台任务如果也被打断，仍需要结果就重新委派或继续它们。"
  );
}

function defaultSleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

/**
 * Resume the sessions marked by a previous nixos_apply handoff.
 * @param options.dir - marker directory.
 * @param options.services - a context (or test double) exposing `agents`,
 *   `sessions` and `sessionController`.
 * @param options.log - logger with optional `warn`/`info`.
 * @param options.delayMs - wait after Host startup before scanning.
 * @param options.sleep - test hook for the delay.
 * @param options.isDisposed - returns true once the owning plugin is disposed.
 * @param options.createUserMessage - test hook replacing the dynamic dsh-llm import.
 * @returns per-marker outcomes (for tests and logs).
 */
export async function resumeApplyMarkers({
  dir,
  services,
  log = console,
  delayMs = 0,
  sleep = defaultSleep,
  isDisposed = () => false,
  createUserMessage,
}) {
  const outcomes = [];
  if (delayMs > 0) await sleep(delayMs);
  if (isDisposed()) return outcomes;
  const entries = listApplyMarkers(dir);
  for (const entry of entries) {
    if (isDisposed()) break;
    if (entry.error) {
      log?.warn?.(`nixos-shell: dropping unreadable nixos_apply resume marker ${entry.file}: ${entry.error.message ?? entry.error}`);
      removeApplyMarker(entry.file);
      outcomes.push({ file: entry.file, outcome: "corrupt" });
      continue;
    }
    let outcome;
    try {
      outcome = await resumeOne(entry.marker, { services, log, isDisposed, createUserMessage });
    } catch (error) {
      log?.warn?.(`nixos-shell: nixos_apply resume failed for ${entry.marker.sessionId} (marker kept): ${error?.message ?? error}`);
      outcomes.push({ file: entry.file, outcome: "error", error });
      continue;
    }
    outcomes.push({ file: entry.file, outcome });
    // "keep" leaves the marker for the next Host start (e.g. writer-held).
    if (outcome === "drop") removeApplyMarker(entry.file);
  }
  return outcomes;
}

async function resumeOne(marker, { services, log, isDisposed, createUserMessage }) {
  const { agents, sessions, sessionController } = services ?? {};
  if (!sessionController || typeof sessionController.resolveAgent !== "function") {
    log?.warn?.("nixos-shell: sessionController unavailable; nixos_apply resume skipped");
    return "keep";
  }
  const resolved = await sessionController.resolveAgent(marker.sessionId);
  if (resolved && typeof resolved === "object" && "error" in resolved) {
    const error = resolved.error;
    const code = error && typeof error === "object" ? error.code : undefined;
    if (code === "session/writer-held") {
      log?.warn?.(`nixos-shell: session ${marker.sessionId} is writer-held; nixos_apply resume kept for next start`);
      return "keep";
    }
    log?.info?.(`nixos-shell: not resuming ${marker.sessionId} (${code ?? "resolve failed"})`);
    return "drop";
  }
  const agent = resolved && typeof resolved === "object" ? resolved.agent : undefined;
  if (!agent || !agent.session) {
    log?.warn?.(`nixos-shell: resolveAgent returned no agent for ${marker.sessionId}`);
    return "drop";
  }
  if (agent.status === "running" || agents?.get?.(marker.sessionId)?.status === "running") {
    log?.info?.(`nixos-shell: session ${marker.sessionId} is already running; nixos_apply resume skipped`);
    return "drop";
  }
  let events;
  if (typeof agent.session.readEvents === "function") {
    events = await agent.session.readEvents();
  } else if (typeof agent.session.snapshotEvents === "function") {
    events = agent.session.snapshotEvents();
  } else {
    log?.warn?.(`nixos-shell: session ${marker.sessionId} has no readable event log; nixos_apply resume skipped`);
    return "drop";
  }
  const turn = latestTurnState(events);
  if (!turn.latestTurnInterrupted) {
    log?.info?.(`nixos-shell: session ${marker.sessionId} latest turn was not interrupted; nixos_apply resume dropped`);
    return "drop";
  }
  if (typeof marker.seq === "number" && typeof turn.latestTurnStartSeq === "number" && turn.latestTurnStartSeq > marker.seq) {
    log?.info?.(`nixos-shell: session ${marker.sessionId} latest turn started after the apply call; nixos_apply resume dropped`);
    return "drop";
  }
  let makeMessage = createUserMessage;
  if (typeof makeMessage !== "function") {
    const llm = await import("@deepseek-ai/dsh-llm");
    makeMessage = llm.createUserMessage;
  }
  if (typeof makeMessage !== "function") throw new Error("createUserMessage is unavailable");
  const text = marker?.resumeKind === "peer" ? buildPeerContinuationText(marker) : buildApplyContinuationText(marker);
  const deliver = async () => {
    agent.followup(makeMessage({
      content: [{ type: "text", text }],
      source: { kind: RESUME_SOURCE_KIND },
    }));
    if (sessions && typeof sessions.flush === "function") {
      try {
        const stored = await sessions.flush(agent.session);
        if (stored === false) {
          log?.warn?.(`nixos-shell: continuation for ${marker.sessionId} queued, but session persistence did not confirm the write`);
        }
      } catch (error) {
        // The queued message already starts its turn; a flush failure is not a failed resume.
        log?.warn?.(`nixos-shell: flushing continuation for ${marker.sessionId} failed: ${error?.message ?? error}`);
      }
    }
  };
  if (typeof agents?.withoutInitiator === "function") await agents.withoutInitiator(deliver);
  else await deliver();
  log?.info?.(`nixos-shell: resumed ${marker.sessionId} after nixos_apply handoff`);
  return "drop";
}

/**
 * Install the startup watcher on the plugin context.
 * Uses an optional `ctx.inject` scope so the plugin never fails to activate in
 * compositions without the session services (e.g. a preset-only NixOS shell).
 * @param ctx - plugin context.
 * @param options.dir - marker directory.
 * @param options.delayMs - delay after the services are ready before scanning.
 * @param options.logger - logger for resume diagnostics.
 */
/**
 * 为「nixos_shell 自己重启了 dsh」写续跑标记（2026-12-31 加）。
 *
 * 由来：续跑此前只有 `nixos_apply --stage switch` 会 arm（写 marker）。用
 * `nixos_shell` 跑 `systemctl restart dsh` 的会话重启后没有 marker，watcher
 * 什么也不做——会话停在「已停止」。这里与 apply 那套共用 marker 格式与
 * watcher，只多一个 `cause: "shell-restart"`，让续跑文案说人话（不是「你调用了
 * nixos_apply --stage switch」）。
 *
 * 只给普通会话写（subagent 不写）。任何失败只记日志——续跑是加分项，不能
 * 因为写 marker 失败就打断重启命令本身。
 * @returns 诊断计数；不抛异常。
 */
export function armResumeAfterShellRestart({ dir, unit, statusFile, exec, agents, log } = {}) {
  const result = { resumeArmed: false, peerResumeMarkers: [] };
  const sid = exec?.agent?.id;
  const origin = exec?.agent?.session?.header?.origin;
  if (typeof sid !== "string" || sid === "" || origin === "subagent") return result;
  const createdAt = new Date().toISOString();
  const seq = exec?.agent?.session?.seq;
  try {
    result.resumeMarker = writeApplyMarker(dir, {
      version: 1,
      resumeKind: "caller",
      cause: "shell-restart",
      sessionId: sid,
      unit,
      statusFile,
      seq: typeof seq === "number" ? seq : undefined,
      createdAt,
    });
    result.resumeArmed = true;
  } catch (error) {
    result.resumeError = String(error?.message ?? error);
    log?.warn?.(`nixos-shell: failed to write shell-restart resume marker: ${result.resumeError}`);
  }
  try {
    for (const target of collectPeerResumeTargets(agents, sid)) {
      try {
        writeApplyMarker(dir, {
          version: 1,
          resumeKind: "peer",
          cause: "shell-restart",
          sessionId: target.sessionId,
          callerSessionId: sid,
          unit,
          statusFile,
          seq: target.seq,
          createdAt,
        });
        result.peerResumeMarkers.push(target.sessionId);
      } catch (error) {
        (result.peerResumeErrors ??= []).push({ sessionId: target.sessionId, error: String(error?.message ?? error) });
        log?.warn?.(`nixos-shell: failed to write shell-restart peer resume marker for ${target.sessionId}`);
      }
    }
  } catch (error) {
    result.peerResumeErrors = [{ sessionId: "*", error: String(error?.message ?? error) }];
  }
  return result;
}

export function installApplyResumeWatcher(ctx, { dir, delayMs, logger }) {
  if (typeof ctx?.inject !== "function") return;
  ctx.inject(["agents", "sessions", "sessionController"], (scope) => {
    if (globalThis[WATCHER_GUARD] !== undefined) return;
    const token = Symbol("nixos-shell-apply-resume");
    globalThis[WATCHER_GUARD] = token;
    let disposed = false;
    const release = () => {
      if (globalThis[WATCHER_GUARD] === token) delete globalThis[WATCHER_GUARD];
    };
    const work = resumeApplyMarkers({
      dir,
      services: scope,
      log: logger ?? scope.logger ?? console,
      delayMs,
      isDisposed: () => disposed,
    }).catch((error) => {
      logger?.warn?.(`nixos-shell: nixos_apply resume scan failed: ${error?.message ?? error}`);
    }).finally(release);
    if (typeof scope.effect === "function") {
      scope.effect(() => () => {
        disposed = true;
        release();
      }, "nixos-shell: apply-resume watcher");
    }
    void work;
  });
}
