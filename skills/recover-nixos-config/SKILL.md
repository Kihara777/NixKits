---
name: recover-nixos-config
description: 当用户误删 /etc/nixos 目录下的文件（flake.nix、flake.lock 等）时，从 Nix store 中恢复。
---

# 恢复误删的 /etc/nixos 文件

当 `/etc/nixos` 下的文件被误删，但 NixOS 系统此前已从该配置成功构建过，
则构建时被 Nix 收进 store 的 flake 源码（`flake.nix`、`flake.lock` 及本地模块）仍留在 Nix store 中，可以恢复。

> **范围限制**：本机 `/etc/nixos` 是 git flake，Nix 只把**被 git 跟踪**的文件拷进 store。
> 未跟踪/被 `.gitignore` 忽略的文件、以及仓库外 `path:` input（如 `nixos-secrets`）**不在** `*-source` 快照里，不能从这里恢复——它们需要从原目录或自己的备份恢复。

## 第 1 步：在 Nix store 中定位 flake 源码

每次成功构建都会留下该次 flake 的源码快照（`*-source`）。按主机名搜索候选：

```bash
grep -rl '<HOSTNAME>' /nix/store/*-source/flake.nix 2>/dev/null
```

快照包含构建时 `/etc/nixos` 中**被 git 跟踪**的文件：
- `flake.nix`
- `flake.lock`
- 本地模块（如 `system.nix`、`home.nix`、`spec/` 等）

## 第 2 步：确认要恢复的那份快照

**不要用 store path hash 大小判断新旧**——hash 是内容哈希，不编码时间；store 里的 mtime 也不可靠。用以下办法定位与当前代匹配的来源：

```bash
# 当前系统世代（无需 root；dsh 内可用 nixos_cli op=generations）
nixos generation list
readlink /nix/var/nix/profiles/system
# 传统实现需要 root：
sudo nixos-rebuild list-generations
```

然后把候选的 `flake.nix` / `flake.lock` 与 `/etc/nixos` 中尚存文件对比，或求值候选、比对它产出的 toplevel 与当前 `/run/current-system` 是否一致。也可看 `nix flake metadata /etc/nixos` 给出的当前 store 源码路径作为线索。与当前代匹配的那份快照包含构建当前运行系统的配置。

## 第 3 步：验证内容

检查 `flake.nix` 与 `flake.lock` 是否和预期主机/模块一致：

```bash
head -1 /nix/store/<hash>-source/flake.nix
ls /nix/store/<hash>-source/
```

## 第 4 步：恢复已删除的文件

把需要的文件复制回 `/etc/nixos/`，只恢复丢失的文件：

```bash
cp /nix/store/<hash>-source/flake.nix  /etc/nixos/flake.nix
cp /nix/store/<hash>-source/flake.lock /etc/nixos/flake.lock
```

**恢复后必须让 git 重新跟踪它们**：`/etc/nixos` 是 git flake，未 `git add` 的文件不会被 Nix 放进 store，下一步会报 `Path '...' in the repository is not tracked by Git`。

```bash
git -C /etc/nixos add flake.nix flake.lock <恢复的其他文件>
# 或者绕过 git 过滤做临时验证：nix flake check path:/etc/nixos
```

## 第 5 步：验证

```bash
git -C /etc/nixos status --short
nix flake check /etc/nixos
# 更完整的配置验证：构建但不激活（按环境选择）
#   DSH NixOS 模式：nixos_apply(stage="build", flakeDir="/etc/nixos")（成功后再 stage="switch"）
#   其他环境：sudo nixos apply -y /etc/nixos（或 sudo nixos-rebuild build --flake /etc/nixos）
```

> **工具适配**：在 DSH NixOS 模式中，恢复后的构建/切换用 `nixos_apply` 两阶段（build 通过才 switch），只读世代用 `nixos_cli(op="generations")`；需要 root 的 shell 命令经 `nixos_shell(sudo=true, justification=...)`。本技能是泛用核心，其他环境用普通 `sudo` 命令。
