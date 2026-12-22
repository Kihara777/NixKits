# nixos-garbage-cleanup (Skill)

[中文](../../zh/skills/nixos-garbage-cleanup.md) | English | [日本語](../../ja/skills/nixos-garbage-cleanup.md)  | [偽中国語](../../pcn/skills/nixos-garbage-cleanup.md)

> Interactive NixOS disk-cleanup skill. The default keyword `垃圾清理` runs survey → interactive multi-select → confirmation → execution → detailed report; the `dey-run` keyword runs a read-only preview without deleting anything.

## Info

| Item | Value |
|------|-------|
| Type | Coding Agent Skill |
| Path | `skills/nixos-garbage-cleanup/SKILL.md` |
| Injection | `nixosModeSkills` in `packages/dsh-nixos-shell.nix` (bundled at build time into `presets/nixos-mode/skills-nixos/`; shared by NixOS mode, maintenance mode and Fuli mode) |
| Default entry keywords | `垃圾清理`, `清理垃圾`, `磁盘清理`, `清理磁盘`, `清理空间`, `磁盘满了` |
| dey-run entry keywords | Prefix a default keyword with `模拟`, `只读`, or `测试` (e.g. `模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`); or `dey-run` (alias `dry-run`) |

## Features

- **Survey first (read-only)**: `df`/`du`, journal usage, Nix store closure and generations, Trash, caches, downloads, generated project outputs
- **Interactive questions before every key operation**: `ask_user_question` multi-select for cleanup scope (path, estimated free space, risk), then a second confirmation with exact paths/commands; unselected items are never touched
- **dey-run preview mode**: read-only survey, selectable preview scope and estimated reclaimable space; no deletion, vacuum, GC or modification (`nix-collect-garbage --dry-run` is not strictly read-only and is forbidden in preview)
- **Safety boundaries**: path validation inside expected roots, no symlink traversal, no source/material/unselected deletion; explains Nix pitfalls (`nix store optimise` only deduplicates; `nixos generation delete --all -y` loses rollback points, needs root, and frees nothing until GC)
- **Detailed report**: before/after `df` and inode usage, per-item before/freed/result/verification, retained items, risks/failures, commands and exit codes, follow-ups

## Usage

| Scenario | Trigger |
|------|------|
| Interactive cleanup | User says `垃圾清理`, `磁盘满了`, `清理空间`, etc. |
| Read-only preview | User says `模拟垃圾清理`, `只读清理空间`, `测试磁盘清理`, or `dey-run` (`dry-run`) |
| Nix space investigation | Inspect store closure, generations, unreachable paths and GC estimate |
| Post-cleanup audit | Needs a report of scope, freed space and retained items |
