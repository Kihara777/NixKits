# dsh-nixos-shell

[中文](../zh/dsh-nixos-shell.md) | English | [日本語](../ja/dsh-nixos-shell.md)  | [偽中国語](../pcn/dsh-nixos-shell.md)

A DeepSeek Harness (DSH) plugin for NixOS scenario capabilities — a **single plugin consolidating** shell execution, tool bootstrap, sudo-daemon routing, and read-only NixOS diagnostics. Functional requirements derive from the `nixos-modern-cli` skill scenarios (declarative immutable NixOS, minimal PATH, modern CLI, system maintenance, Nix store path pitfalls).

## Basic Info

| Item | Value |
|------|-------|
| Type | DSH Host plugin (npm package) |
| npm name | `@kihara777/dsh-nixos-shell` |
| Version | `0.1.0` |
| License | MIT |
| Requirements | Host dsh tree (`subprocess`/`timer`/`tools` capability seams and peer deps) |
| Supersedes | `dsh-nix-shell` (shell tool + sudo daemon) and `dsh-skill-nixkits` (7 skill plugins, abandoned) |

## Tools

### nixos_shell — shell executor

| Parameter | Description |
|-----------|-------------|
| `command` | Shell command to execute (required) |
| `tools` | Optional POSIX tool names; the command runs via `nix shell nixpkgs#<pkg>… --command`. Whitelist: python3, python, grep, ls, cat, head, tail, wc, tr, sort, mkdir, rm, cp, mv, find, env, sed, bash, awk, git, curl, jq, ripgrep, rsync, htop, tree, unzip. You usually do not need to fill this: when a command fails with `command not found`, the tool bootstraps it from the build-time shell index and reports what it installed in the result's `bootstrap` field |
| `allowHeavy` | Authorize bootstrapping a package with a large closure (>300 MB) or not already in the local store; only needed when automatic bootstrap asks for authorization |
| `workdir` / `timeoutMs` / `env` | Working directory / timeout (capped by config) / extra environment (merged over the injected NixOS PATH) |
| `run_in_background` | When `true`, registers a dsh-jobs background job and returns a job id immediately (read with `job_output`, stop with `job_kill`; no client-side timeout — `sudo: true` jobs carry the daemon's per-request cap). Use for long commands such as `nixos-rebuild` so tool results aren't lost to execution time. Local jobs stream incremental output; `sudo: true` jobs run over daemon protocol v3, where `job_kill` cancels via an explicit in-band cancel line. **Note**: a rebuild restarts the dsh service during activation (plugin paths are baked into the service unit), which clears in-process job records — after one, verify completion via `nixos_cli op=generations`; the command itself keeps running to completion in the daemon (a disconnect is never a cancel) |
| `sudo` / `justification` | Enabled when the sudo daemon socket is detected: `sudo: true` routes the request to the external root executor; `justification` is required and echoed with the result |

Behavior: prefers the PATH-resolvable `bash`, falls back to a Nix store shell path (fixing the stock tool's `spawn bash ENOENT`); injects a full NixOS PATH into every child; output truncation with spill files.

### nixos_cli — read-only NixOS diagnostics

| op | Description |
|----|-------------|
| `capabilities` | Probes nixos / nix-command / resolved shell / sudo daemon, returns the recommended rebuild command and the traditional→modern command map |
| `system-status` | `systemctl is-system-running` + failed units list |
| `generations` | System profile generations, newest first; `limit` default 20, max 200; returns the current generation and the total count |
| `journal` | Journal tail for one unit (`unit` required, accepts `*`/`%` globs, trailing `@` auto-appends `*` for all template instances; `lines` default 50, max 500) |
| `audit-store-paths` | Scans `~/.gitconfig`/`~/.bashrc`/`~/.zshrc`/`~/.profile` for absolute `/nix/store/` references (stale after gc), checks the git credential helper form and emits the fix rule |
| `apply-status` | Reads `nixos_apply` state files: build records in `$DSH_HOME/nixos-apply/*.status`, switch transient units in `/run/nixos-apply/<unit>.status` (`running …` / `done … exit=N`) |

### nixos_apply — two-stage config apply

| Parameter | Description |
|-----------|-------------|
| `stage` | `build` (default, synchronous): runs `nixos build` only, never touches the running system, fails loudly; `switch`: activates detached in a transient systemd unit (restarts dsh) and immediately returns `unit` / status-file path |
| `flakeDir` | Config directory, default `/etc/nixos`; build and switch must use the same `flakeDir` (switch is refused unless that directory's latest build exited 0) |
| `justification` | Required with `stage=switch`: one sentence explaining why this activation is needed |
| `timeoutMs` | `stage=build` only: build timeout (capped by plugin config) |

`build` returns `ok`/`exitCode`/`stderrTail` synchronously; `switch` returns `{ detached: true, unit, statusFile, caller, note }` — **handoff is not the outcome**: read `nixos_cli op=apply-status` until `done … exit=0`, then confirm with `op=generations`.

**Resume after restart** (2026-12-23, peer sessions added): on a successful handoff, besides the caller's `resumeKind: "caller"` marker (ordinary sessions only), the tool enumerates other ordinary sessions with `status === "running"` from `ctx.get("agents").list()` and writes a `resumeKind: "peer"` marker for each (carrying `callerSessionId`, `unit`, `statusFile`, `flakeDir`, `seq`) under `$DSH_HOME/nixos-shell/apply-resume/<session>.json`; results report `peerResumeMarkers` / `peerResumeErrors`. After the activation restarts dsh, the next Host start checks each marked session's latest turn: if it was interrupted (open / interrupted / disposed) and that turn is not newer than the marker, it injects a Chinese continuation message with source `nixos-apply-resume` via `resolveAgent` + `followup` and `sessions.flush`; a completed turn or a newer turn started after the apply call drops the marker. The caller's message asks to read `op=apply-status` / `op=generations` first; a peer's message explains that **another session** called `nixos_apply --stage switch` (with caller session id, unit, status file and flake dir), warns that subprocesses / background jobs / subagents were killed, asks to verify side effects before retrying, and only checks `apply-status` / `generations` when its task depends on the activation. Subagent sessions and failed handoffs write no marker; plugin config `applyResume` (default `true`) turns this off and `applyResumeDelayMs` (default `1500`) delays the startup scan. Between a successful handoff and the actual dsh restart, the tool also re-enumerates peers every `applyResumePeerSyncMs` (default `500`) and rewrites markers as their seq advances, for `applyResumePeerSyncWindowMs` (default 10 minutes), covering sessions that only start running after the handoff; the watcher stops when the window expires or the plugin unloads.

Mutating maintenance (`nix store gc`, `nix store optimise` via `nixos_shell(sudo=true, justification=...)`; system config apply via `nixos_apply`) — escalation always carries an explicit justification.

## Embedded tool skills (tool-skills)

The plugin package ships one embedded **tool-adapter** skill for every tool it owns (`packages/dsh-nixos-shell/tool-skills/`, registered at apply time by `lib/tool-skills.js` / `@kihara777/dsh-nixos-shell/tool-skills`; mounted in nixos-mode and inherited by fuli-mode / lampkeeper mode). The generic skill core (`skills/`) is still distributed as before; the adapters only explain how to drive the tool, its boundaries and anti-patterns, and which generic skill to load:

| Tool | Embedded adapter skill | Generic core skill(s) |
|------|------------------------|-----------------------|
| `nixos_shell` | `nixos-shell` | `nixos-modern-cli`, `nixos-garbage-cleanup`, `nixos-specialisation-tuning`, `recover-nixos-config` |
| `nixos_cli` | `nixos-cli` | `nixos-modern-cli`, `nixos-garbage-cleanup`, `nixos-specialisation-tuning` |
| `nixos_apply` | `nixos-apply` | `nixos-modern-cli`, `nixos-specialisation-tuning`, `recover-nixos-config` |

Missing any tool's `SKILL.md`, a mismatched frontmatter `name`, or an unregistered skill directory makes apply throw (no silent degradation).

## Architecture

```
nixos-shell plugin
├─ nixos_shell ── local: ctx.subprocess (PATH injection + spill/timeout)
│                └─ sudo: Unix socket → nixkits-sudo@.service (root, systemd socket-activated)
└─ nixos_cli ──── read-only local execution (systemctl / profile symlinks / journalctl / config-file scans)
```

The sudo daemon is a systemd socket-activated root executor (`nixkits-sudo-exec.js`, shipped with the plugin): one request per connection, JSON protocol (v3: the client writes one request line and keeps the connection open; the daemon executes on the first line and writes the response when done; any input line after the request means explicit cancel — SIGTERM to the child's whole process group, then SIGKILL after a grace period, since killing only the shell wrapper would leave orphaned grandchildren holding the pipe write-ends and hang the daemon — the in-band mechanism behind `job_kill`). **A disconnect is not a cancel**: a rebuild's activation stage restarts the dsh service, dropping the connection — treating that as cancel would kill the switch mid-activation and leave a partially activated system, so on peer loss the child keeps running detached to completion (daemon-side cap 6 hours, used automatically for rebuild commands). Access control at the socket file (owned by the dsh service user, `0600`). PATH merge order: inherited env first, explicit NixOS profile PATH second (template-unit systemd default PATH contains only base store paths).

### Rebuild / dsh-restart auto-detach

`nixos_shell` recognises `nixos-rebuild` / `nixos apply` / `systemctl restart dsh` commands (with `sudo: true`) and wraps them in a `systemd-run --collect` transient unit (own cgroup): the call returns the unit name immediately (`detachedUnit` in the result). Reason: run through the daemon, the dsh restart or socket stop these commands trigger would kill the calling chain itself (the @ instance and its children share one cgroup, or the harness process hosts this very call), dying mid-activation, leaving the socket down, and losing the call result. Detached execution lets the process run to completion; follow progress via `nixos_cli op=journal unit=nixkits-rebuild-<id>` and verify via `nixos_cli op=generations`.

(`nixos_apply`'s switch returns `unit`, not `detachedUnit`.) Detached calls never claim the build outcome: they return `detached: true` + `detachedUnit` + `note` with `exitCode` `null` (systemd-run only hands off — a successful handoff is not a successful build); the real result must always be verified via journal/generations.

The module pairs this with stable mount points (see dsh.md): plugin package updates no longer change the dsh/sudo unit content, so an ordinary rebuild restarts nothing; plugin updates take effect via an explicit `systemctl restart dsh` (equally auto-detached), while the sudo executor spawns per connection and new connections use the new script automatically.

The sudo socket is validated at CALL time, not apply time: the socket disappears briefly during a rebuild's activation, so a session booted in that window does not permanently lose the `sudo` parameter — it works again as soon as the socket is back.

## Usage

Recommended: declarative install via the `nixkits.dsh` module (node_modules injection + generated composition row):

```nix
{
  nixkits.dsh = {
    sudo.enable = true;                 # deploys the sudo daemon and injects NIXKITS_SUDO_SOCKET
    plugins.packages = [{
      package = pkgs.dsh-nixos-shell;
      id = "nixos-shell";
      name = "@kihara777/dsh-nixos-shell";
    }];
  };
}
```

Tool calls:

```
nixos_shell(command = "nix flake check", tools = ["git" "jq"])

# Mutating maintenance: run as root through the sudo daemon
nixos_shell(command = "nixos-rebuild switch --flake /etc/nixos", sudo = true, justification = "...")

nixos_cli(op = "capabilities")
nixos_cli(op = "journal", unit = "dsh", lines = 30)
nixos_cli(op = "audit-store-paths")
```

## Distributed modes

This package ships two **Agent presets (modes)**; their behavior, composition structure, persona row schema, derivation maintenance rules, and install snippets all live in their own dedicated docs:

| Mode | id | Description | Doc |
|------|-----|------|------|
| NixOS模式 | `nixos` | host validation + `nixos_shell` / `nixos_cli` + development prompts | [modes/nixos.md](modes/nixos.md) |
| 狐莉模式 | `fuli` | derived from NixOS模式; doc / log / update-check skills + maintenance workflow, plus the `rea-mcp` bridge to the REA MCP server (this session only) | [modes/fuli.md](modes/fuli.md) |

Both are emitted **as patch rows** into the profile's `cordis.patch.yml` by the module through `nixkits.dsh.presets.nixosMode` / `presets.fuliMode` (as of dsh 0.2.0 nothing is written to `$DSH_HOME/.agent-presets/<id>`):

```nix
{
  nixkits.dsh = {
    plugins.packages = [{
      package = pkgs.dsh-nixos-shell;
      id = "nixos-shell";
      name = "@kihara777/dsh-nixos-shell";
    }];
    presets.nixosMode = true;
    presets.fuliMode = true;
  };
}
```

The gate entry is the in-package subpath `@kihara777/dsh-nixos-shell/nixos-gate`, mounted only in the preset composition; global sessions are unaffected. The third mode, 新闻三要素模式, is **not shipped by this package** but by the standalone package `dsh-preset-news-three-elements` — see [modes/news-three-elements.md](modes/news-three-elements.md).
