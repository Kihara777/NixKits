# NixKits

[中文](../README.md) | English | [日本語](README.ja.md)  | [偽中国語](README.pcn.md)

NixKits — a collection of software, patches, NixOS modules, and AI coding assistant skills.

## Quick Start

```nix
# Remote
inputs.nixkits.url = "github:Kihara777/NixKits";

# Local
inputs.nixkits.url = "git+file:///path/to/NixKits";
```

## Software

Platform support falls into two groups: most packages declare `lib.platforms.all` (no platform restriction), while those bound by upstream binaries or modules (`codewhale`, `godot-ai`, `rea`) are Linux-only. Architecture support also varies per package — see the build badges in each package's documentation.

| Software | Description | Docs |
|---|------|------|
| bili-agent | Bilibili CLI designed for AI agents (`bili`: one JSON per command, zero interaction) | [docs/en/bili-agent.md](en/bili-agent.md) |
| blender-mcp | MCP server for Blender (natural language control of Blender) | [docs/en/blender-mcp.md](en/blender-mcp.md) |
| codewhale | DeepSeek V4 terminal coding agent | [docs/en/codewhale.md](en/codewhale.md) |
| dsh | DeepSeek Harness (DSH) — Everything is a Plugin | [docs/en/dsh.md](en/dsh.md) |
| dsh-alpha | DeepSeek Harness (DSH) — alpha development channel (0.4.0-rc.1) | [docs/en/dsh.md](en/dsh.md) |
| godot-ai | MCP server and AI tools for the Godot engine | [docs/en/godot-ai.md](en/godot-ai.md) |
| kitsfmt | Nix formatter (AST sorting + best-practice auto-fixes) | [docs/en/kitsfmt.md](en/kitsfmt.md) |
| opencode-telegram | Telegram Bot client for OpenCode | [docs/en/opencode-telegram.md](en/opencode-telegram.md) |
| rea | Reverse-engineering CLI and MCP server — take an agent from app behavior down to native binaries (static analysis needs no external engine) | [docs/en/rea.md](en/rea.md) |
| ruyi<br>ruyi-beta<br>ruyi-alpha | RuyiSDK Package Manager (RISC-V dev tools)<br>stable 0.54.0 · beta 0.55.0-beta.20261120 · alpha 0.56.0-alpha.20261123 | [docs/en/ruyi.md](en/ruyi.md) |

## Plugins

DeepSeek Harness (DSH) components are listed separately from software (mounting instructions in [docs/en/dsh.md](en/dsh.md)):

| Plugin | Description | Docs |
|--------|-------------|------|
| dsh-nixos-shell | Consolidated NixOS operations (`nixos_shell` executor / tool bootstrap / sudo-daemon routing, `nixos_cli` read-only diagnostics, `nixos_apply` two-stage config apply, plus embedded tool-adapter skills for its three tools) | [docs/en/dsh-nixos-shell.md](en/dsh-nixos-shell.md) |
| dsh-api-balance | API usage balance — adds a 「Usage / Balance」 tab switch to the webui usage ring (left of the send button): account balance, today / this-month / 30-day consumption with charts; the platform token is auto-scanned from local browser sessions by default (manual connect as fallback). **Moved to its [own repository](https://github.com/Kihara777/dsh-api-balance); this repo keeps thin wrapper packages for declarative installation (stable pins the npm tarball, unstable builds from main)** | [docs/en/dsh-api-balance.md](en/dsh-api-balance.md) |
| dsh-gemini-api | Gemini multimodal delegation — after user approval, hands text/image/audio/video/PDF understanding, image/video/music generation, and 3D (Gemini subagent + Blender) to Google Gemini / AI Studio. **Moved to its [own repository](https://github.com/Kihara777/dsh-gemini-api); this repo keeps a thin wrapper package for declarative installation** | [docs/en/dsh-gemini-api.md](en/dsh-gemini-api.md) |
| dsh-linghu | DSH plugin "Linghu": control a Linglong Host through the shared linghud service — info/config/test tools aligned one-to-one with the linghu-qt pages, the Ms. Linghu local assistant, Linglong detection with remote connections (socket / TCP / SSH tunnel), and a bundled skill. **Source lives in its [own repository](https://github.com/Kihara777/msfox-linghu); this repo keeps a thin wrapper package** | [dsh-plugin](https://github.com/Kihara777/msfox-linghu/tree/main/dsh-plugin) |

> **DSH plugin index**: NixKits DSH plugins are published as a format-1 index for the DSH Discover tab: <https://kihara777.github.io/NixKits/index.json> (source `site/index.json`, published to gh-pages automatically). Currently lists the directly installable bundles `@kihara777/dsh-api-balance`, `@kihara777/dsh-gemini-api`, `@kihara777/dsh-linghu` and `@kihara777/dsh-preset-news-three-elements` (the bundle form of 新闻三要素模式); `dsh-nixos-shell` and other plugins injected only by the NixOS module are not in the index.

## Modes

Agent presets (session shapes) sit at the same level as plugins, each with its own dedicated doc:

| Mode | id | Description | Distribution | Doc |
|------|-----|------|---------|------|
| NixOS模式 | `nixos` | Verifies a NixOS host at init (refuses everything otherwise); loads `nixos_shell`/`nixos_cli`/`nixos_apply`, three embedded tool-adapter skills plus the NixOS development guidance | inside the dsh-nixos-shell package, patch row | [docs/en/modes/nixos.md](en/modes/nixos.md) |
| 狐莉模式 | `fuli` | Derived from NixOS模式; **the boundary of what is released to the community** — injects the maintenance/documentation/update-check/upstream-contribution/self-maintenance skills plus the layered maintenance prompts, and bridges REA's MCP server into this session through `rea-mcp` (about 207 `mcp__rea__*` tools, visible only to this session) | inside the dsh-nixos-shell package, patch row | [docs/en/modes/fuli.md](en/modes/fuli.md) |
| 新闻三要素模式 | `news-three-elements` | **read-only** creation mode derived from minimal mode: the "three elements of news" are the three protagonists who must all appear, material comes first (only what cannot be tied back is refused), co-created material is searched and re-skinned (no search, no dispatch), it fetches the skill package online, opens with a three-way picker, and refuses anything not written in Simplified Chinese | **standalone package** `dsh-preset-news-three-elements` (also installable through the plugin index as a bundle) | [docs/en/modes/news-three-elements.md](en/modes/news-three-elements.md) |

> The first two (NixOS模式 / 狐莉模式) ship inside the dsh-nixos-shell package: `nixkits.dsh.presets.nixosMode` / `.fuliMode` each merge one `preset.patch.yml` into the profile's `cordis.patch.yml` as a patch row (dsh 0.2.0 **no longer copies directories**); 新闻三要素模式 comes from the standalone package `dsh-preset-news-three-elements`, and `nixkits.dsh.presets.newsThreeElements` assembles its `share/dsh-agent-presets/news-three-elements` into `$DSH_HOME/.agent-presets/` for that patch row's relative paths. See the "Modes" section of [docs/en/dsh.md](en/dsh.md).

## Development

`nix develop` ready-to-use environments. First, add the registry:

```bash
nix registry add nixkits github:Kihara777/NixKits
```

| Environment | Command | Doc |
|---------|---------------|-----|
| opencode | `nix develop nixkits#opencode` | [en/opencode-devshell.md](en/opencode-devshell.md) |
| ruyi | `nix develop nixkits#ruyi` | [en/ruyi-devshell.md](en/ruyi-devshell.md) |
| ruyi-beta | `nix develop nixkits#ruyi-beta` |  |
| ruyi-alpha | `nix develop nixkits#ruyi-alpha` |  |

## Patches

Standalone overlays, not included in `default`:

| Patch | Description | Docs |
|------|------|------|
| rcc-fix | Fixes 2-in-1 device experience for asusctl | [docs/en/rcc-fix.md](en/rcc-fix.md) |
| asusd-pd-profile | Selects platform profile by power source (USB-C PD vs native AC) | [docs/en/asusd-pd-profile.md](en/asusd-pd-profile.md) |
| asusd-thermal-guard | Thermal watchdog: steps the profile down when overheating, restores after cooling | [docs/en/asusd-thermal-guard.md](en/asusd-thermal-guard.md) |
| comfyui | ComfyUI ROCm integration (GFX override / device access / kernel params) | [docs/en/comfyui.md](en/comfyui.md) |
| efl-cross-fix | Fixes efl cross-compilation code-gen tooling | [docs/en/efl-cross-fix.md](en/efl-cross-fix.md) |
| breeze-black | Plasma 6 high-contrast Breeze Black accessibility theme | [docs/en/breeze-black.md](en/breeze-black.md) |
| codewhale-sudo | overlay — restore sudo (blocked since codewhale v0.9.0) (ptrace interceptor) | [docs/en/codewhale-sudo.md](en/codewhale-sudo.md) |

> ⚠️ Patches are overlays that modify upstream nixpkgs packages rather than independent builds, and are not in the binary cache.


## Skills

For AI coding assistants:

> Skills in this project are primarily aimed at Chinese-speaking users and Chinese open-source models. All SKILL.md files are written in Chinese.

| Skill | Description | Docs |
|------|------|------|
> ⚠️ **Claude Code** has been removed from nixkits-skills install targets. The software implements nationality inference based on user data, crossing a security boundary. See [nixkits-skills docs](en/skills/nixkits-skills.md).
| news-three-elements | Fabricate Russian-style news flashes — the "three elements of news" are Bulannikov, Yudintsev and Buyanov, the three protagonists who must all appear (game-mechanic jokes + a material-first refusal service) | [docs/en/skills/news-three-elements.md](en/skills/news-three-elements.md) |
| nix-flake-update-check | **Generic**: check upstream updates in any nix flake repo and upgrade (per-builder hash flows / flake.lock / patch-embedded versions / nixpkgs drift traps) | [docs/en/skills/nix-flake-update-check.md](en/skills/nix-flake-update-check.md) |
| nixkits-check-updates | NixKits update adapter layer: four-language docs, plugin inventory, maintenance log, historical incident lessons (depends on nix-flake-update-check) | [docs/en/skills/nixkits-check-updates.md](en/skills/nixkits-check-updates.md) |
| nixkits-package-upstream | NixKits upstream-contribution adapter layer (read-only): feasibility ledger, licence-gap handling, four-language sync (depends on upstream-audit) | [docs/en/skills/nixkits-package-upstream.md](en/skills/nixkits-package-upstream.md) |
| nixkits-dsh-plugin-release | NixKits DSH plugin release audit (read-only): readiness and blockers across tests/WCAG/packaging/tag/npm/Release/index/local deployment | [docs/en/skills/nixkits-dsh-plugin-release.md](en/skills/nixkits-dsh-plugin-release.md) |
| nixkits-skills | NixKits skill installer (local/online) | [docs/en/skills/nixkits-skills.md](en/skills/nixkits-skills.md) |
| upstream-audit | **Generic**: submit a self-packaged piece of software upstream to nixpkgs (assess → audit → dry-run → act; covers the AI contribution policy and by-name requirements) | [docs/en/skills/upstream-audit.md](en/skills/upstream-audit.md) |
| nixos-modern-cli | NixOS modern CLI guide (for AI models) | [docs/en/skills/nixos-modern-cli.md](en/skills/nixos-modern-cli.md) |
| agent-self-maintenance | Six mechanisms for agent self-maintenance: journal gate, catchup, facts, self-observation, selfcheck receipt, long-task outcome (stay-or-not) | [docs/en/skills/agent-self-maintenance.md](en/skills/agent-self-maintenance.md) |
| nix-packaging | Packaging from scratch: four-layer acceptance, source routing, two-stage hashes, repo conventions and traps | [docs/en/skills/nix-packaging.md](en/skills/nix-packaging.md) |
| recover-nixos-config | Recover deleted /etc/nixos config from Nix store | [docs/en/skills/recover-nixos-config.md](en/skills/recover-nixos-config.md) |
| translate-pseudocn | Pseudo-Chinese translation (kana stripping + word order conversion from Japanese) | [docs/en/skills/translate-pseudocn.md](en/skills/translate-pseudocn.md) |
| write-maintenance-log | Write MAINTENANCE.md entries per NixKits spec (software updates + bug fixes) | [docs/en/skills/write-maintenance-log.md](en/skills/write-maintenance-log.md) |
| write-project-docs | Write multilingual documentation for any project in NixKits style | [docs/en/skills/write-project-docs.md](en/skills/write-project-docs.md) |
| nixos-specialisation-tuning | Design NixOS specialisation faces and tune llama.cpp on unified-memory devices | [docs/en/skills/nixos-specialisation-tuning.md](en/skills/nixos-specialisation-tuning.md) |
| nixos-garbage-cleanup | NixOS disk cleanup: default keywords run interactive survey/multi-select/confirm/detailed report; prefixing a default keyword with 模拟/只读/测试 or using `dey-run` runs a read-only preview | [docs/en/skills/nixos-garbage-cleanup.md](en/skills/nixos-garbage-cleanup.md) |
| llama-cpp-performance-tuning | Tuning llama.cpp local inference: prefill/decode/concurrency bottlenecks, measured parameter map, MTP sweet spot, bandwidth accounting, concurrent throughput | [docs/en/skills/llama-cpp-performance-tuning.md](en/skills/llama-cpp-performance-tuning.md) |

## Deprecated

Projects that were once maintained and are now deprecated — with the reason and the
replacement — are indexed in [DEPRECATED.md](DEPRECATED.en.md).

## Credits

- **狐莉 (キツのり)** — creator and maintainer
- **小爪 (キツのめ)** — design, development feat. DeepSeek V4.1 Flash
- **小小爪 (キツのめ)** — hardware inference infrastructure feat. llama-cpp-rocm: DeepSeek-V4-Flash-Vision-Exp (UD-IQ3_S)

> [!NOTE]
> 关于 DeepSeek Harness (DSH) 生态 —— 小爪与小小爪使用 dsh-nixos-shell 插件，以及 NixOS模式 / 狐莉模式 Agent 预设武装了自己☆

## License

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](https://github.com/the-shop/mitnc/blob/v1.1/LICENSE)

[MITNC-1.1](../LICENSE) (MIT + No Capture License)

See [`SECURITY.md`](../SECURITY.md) for the security policy, including the list of **already-evaluated external reports** — resolved false positives are not re-litigated.
