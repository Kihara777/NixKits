# nixos-specialisation-tuning (Skill)

[中文](../../zh/skills/nixos-specialisation-tuning.md) | English | [日本語](../../ja/skills/nixos-specialisation-tuning.md)  | [偽中国語](../../pcn/skills/nixos-specialisation-tuning.md)

> Design NixOS specialisation faces and tune llama.cpp local inference on unified-memory (UMA) devices.

## Info

| Item | Value |
|------|-------|
| Type | Coding Agent Skill |
| Path | `skills/nixos-specialisation-tuning/SKILL.md` |

## Features

- **Face architecture**: three-file layout (default face / optional face / shared base), flipping the default face (`sharedModules` + `inheritParentConfig = false`), and override-conflict rules
- **Native face hot-switch**: `nixos-rebuild test --store-path` (no eval/build, keeps boot default, native detach) and the finalisation still needed on top
- **Multiple desktop faces**: plasma + gnome sharing base/network/GUI apps; GNOME high-contrast, magnifier and colour-inversion defaults
- **Boot menu and default face**: Limine default entry (`default_entry: 1` vs `Default` path override), hash-enroll/sign order and guard checks
- **Ownership principle**: put a setting in the module that consumes it, avoiding cross-face side effects
- **llama.cpp tuning**: parameter quick-reference and forbidden items on UMA devices
- **Diagnostic order**: rule out the environment variable before suspecting quantisation or templates
- **Context-cost analysis**: detect the per-turn fixed cost of agent tool schemas
- **Power profiles and thermal management**: pick a profile by supply type (PD / native AC / battery), diagnose fan-curve defects, and use the control-experiment criterion for overheating shutdowns (once the fan saturates, lowering power is the only lever); EC thresholds are invisible to the OS
- **Silent-failure diagnosis**: recognise "service is active but does not work" problems
- **Experiment validity check**: recognise an invalid control experiment

## Usage

Activated by an AI assistant in these situations:

| Situation | Trigger |
|-----------|---------|
| Config split | Need two boot configs: minimal default + optional full |
| Multiple desktops | Add a second desktop face such as gnome sharing the GUI apps |
| Switch optimisation | Face hot-switch should be fast, keep boot default, no hand-written activation script |
| Inference fault | Local llama.cpp emits degenerate output, fails to load, or runs oddly |
| Optimisation call | Need cost/benefit/trade-off, not a single gain figure |
| Hard diagnosis | Service runs normally but the feature does not work |

## Core Principles

| Principle | Detail |
|-----------|--------|
| Never `mkForce` a list attribute | It deletes other modules' contributions; append to `systemPackages` instead |
| Settings belong to their consumer | A face not using a service should not inherit its side effects |
| Measure before claiming a gain | Never put an unmeasured number into advice |
| Read the config log, not just systemd state | Config keys of unloaded modules are silently ignored |
| When experiment contradicts production, suspect the experiment | Not the production environment |
| More clock or precision does not speed up generation | Generation is dependency-latency bound; lower power profiles cost almost no throughput |
| Reuse native `nixos-rebuild test --store-path` for switching | No hand-written detach; target convergence / user instance / network gate still need the finaliser unit |
| Verify a flipped default face option-by-option | `inheritParentConfig=false` does not inherit parent user modules; drvPath changes when a face is added |
