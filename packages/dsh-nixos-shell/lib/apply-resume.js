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
  return (
    "The Harness was restarted while `nixos_apply --stage switch` was activating your NixOS configuration " +
    `(unit \`${unit}\`, status file \`${statusFile}\`, flake directory \`${flakeDir}\`). ` +
    "The user wants you to continue the previous work. " +
    "First read the activation outcome with `nixos_cli op=apply-status` and check the new generation with " +
    "`nixos_cli op=generations` — report a failure honestly instead of assuming success. " +
    "Review the conversation, check the outcome of any interrupted tool calls before repeating them, " +
    "and continue from where you stopped. " +
    "Subagents that were running were interrupted too and will not reply on their own; " +
    "continue them or delegate again if you still need their results."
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
  const text = buildApplyContinuationText(marker);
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
