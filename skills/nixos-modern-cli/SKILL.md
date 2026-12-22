---
name: nixos-modern-cli
description: 在 NixOS 系统上工作时使用。确保正确使用现代 Nix/NixOS CLI、完整的 shell 能力、sudo 权限和正确的系统维护流程；含 Nix store 路径陷阱与密钥/`path:` input 的仓库外组织方式。
---

# NixOS 现代 CLI 指南

## 关键认知：NixOS 不是传统 Linux 发行版

NixOS 是一个声明式、不可变的 Linux 发行版。关键区别：

- **没有 `/usr/bin`、`/usr/lib`** — 所有软件位于 Nix store（`/nix/store`）
- **没有 `apt`、`yum`、`pacman`** — 使用 `nix` 命令或编辑 `/etc/nixos/configuration.nix`（或 flake）
- **没有 `/etc/default/grub`、`/etc/fstab`** — 这些由 NixOS 配置生成
- **Shell PATH 默认不含常用工具** — 使用 `nix shell nixpkgs#<pkg>` 获取临时工具
- **`sudo` 正常工作**，`systemctl` 行为与预期一致
- **应用配置变更必须 rebuild**：`nixos apply`（nixos-cli）或传统 `nixos-rebuild switch`；在 DSH NixOS 模式优先两阶段 `nixos_apply`（见文末「工具适配」）

## 第一步：检查 CLI 能力

获取 shell 访问后，验证可用工具：

```bash
# 检查现代 nixos CLI（首选）
nixos --help 2>/dev/null && echo "nixos-cli available"

# 检查 nix-command（优于传统 nix-* 命令）
nix --help 2>/dev/null && echo "nix-command available"
```

## 现代命令 vs 传统命令

始终优先使用现代等位命令：

| 传统命令 | 现代命令（优先） |
|----------|----------------|
| `nixos-rebuild switch` | `nixos apply /etc/nixos`（nixos-cli 0.16.x：**没有 `nixos rebuild` 子命令**；`-y` 自动确认）；DSH 内优先两阶段 `nixos_apply` |
| `nix-env -iA` | `nix profile install` |
| `nix-shell` | `nix shell` |
| `nix-build` | `nix build` |
| `nix-collect-garbage`（裸） | `nix store gc`（只回收不可达路径；**不会删旧世代**） |
| `nix-collect-garbage --delete-older-than` / `-d` | `sudo nixos generation delete --older-than <时间> -y` / `--all -y` + `sudo nix store gc`（或继续用 `nix-collect-garbage`） |
| `nix-store --optimise` | `nix store optimise`（只去重，不是 GC） |
| `nix-channel --update` | 使用 flake 则不需要 |

如果有 `nixos-cli`（软件包 `nixos-cli`；当前 0.16.x 子命令没有 `rebuild`/`store`）：
```bash
sudo nixos apply -y /etc/nixos        # 构建 + 切换（FLAKE-REF 是位置参数，没有 --flake）
sudo nixos generation delete --all -y # 删全部非当前系统世代（丢回滚点；需 root）
nix store gc                          # 垃圾回收（nix 命令，不是 nixos store）
nix store optimise                    # store 去重（不是 GC）
```

如果只有 `nix-command` / 传统实现：
```bash
sudo nixos-rebuild switch --flake /etc/nixos
nix store gc
nix store optimise
```

## Shell 环境

NixOS 的 shell 环境极简。需要系统 PATH 之外的命令时：

```bash
# 临时 shell，包含所需工具
nix shell nixpkgs#git nixpkgs#ripgrep nixpkgs#curl

# 或进入持久开发 shell
nix develop nixpkgs#<package>
```

### 运行需要 POSIX 工具的脚本

许多 shell 脚本依赖 `grep`、`sed`、`tr`、`head`、`tail`、`python3` 等。
在 NixOS 上这些默认不在 PATH 中。使用 `nix shell` 的 `--command` 标志在齐全的环境中运行脚本：

```bash
# 单条命令，附带所需包
nix shell nixpkgs#python3 nixpkgs#coreutils nixpkgs#gnused \
  nixpkgs#gnugrep nixpkgs#bash --command \
  bash -c 'python3 my_script.py arg1 arg2'

# 复杂多步流程
nix shell nixpkgs#python3 nixpkgs#coreutils nixpkgs#gnused \
  nixpkgs#gnugrep nixpkgs#bash --command bash -c '
cd /path/to/project
python3 install.py 2>&1
ls -la output/
echo "done"
'
```

**Shell 脚本常用包对照：**

| 工具 | 包名 |
|------|------|
| `python3` | `nixpkgs#python3` |
| `grep` | `nixpkgs#gnugrep` |
| `find` | `nixpkgs#findutils` |
| `ls`、`cat`、`head`、`tail`、`wc`、`tr`、`sort`、`mkdir`、`rm` | `nixpkgs#coreutils` |
| `sed` | `nixpkgs#gnused` |
| `bash`（完整版） | `nixpkgs#bash` |
| `awk` | `nixpkgs#gawk` |
| `git` | `nixpkgs#git` |

## 系统维护

### 检查系统状态
```bash
systemctl status
systemctl --failed
```

### 查看日志
```bash
journalctl -xe
journalctl -u <service-name> -f
```

### 更新系统
```bash
cd /etc/nixos
nix flake update
sudo nixos apply -y /etc/nixos
# 旧实现：sudo nixos-rebuild switch --flake .
```

### 清理
```bash
# 查看 / 删除旧 generation（系统 profile 属 root，需要提权）
nixos generation list                  # 或 nixos-rebuild list-generations
sudo nixos generation delete --all -y  # 或 --older-than 7d；会丢回滚点
# 注意：`sudo nix-env --delete-generations old` 操作的是 root 的用户 profile，不是系统世代

# 垃圾回收：删世代只删链接，必须随后 GC 才释放 store 空间
sudo nix store gc
sudo nix store optimise                # 仅 hardlink 去重，不删路径
```

### 服务管理
```bash
sudo systemctl start/stop/restart <service>
sudo systemctl enable/disable <service>
systemctl --user start/stop/restart <service>
```

## 常见陷阱

- **找不到命令？** 包名不一定等于命令名（`rg` → `ripgrep`、`grep` → `gnugrep`、`find` → `findutils`、`python` → `python3`）；先查包名，再 `nix shell nixpkgs#<包>`。在 `nixos_shell` 中命令报 `command not found` 时会按构建期索引自动 bootstrap，结果里的 `bootstrap` 会说明装了什么。
- **`nix` 命令未找到？** 二进制文件在 `/run/current-system/sw/bin/nix`，即使不在 PATH 中也可用完整路径调用
- **安装后找不到二进制？** Nix store 路径不在标准 PATH 中 — 使用完整路径或将包添加到 `environment.systemPackages`
- **`nix-env` 变更不持久？** `nix-env` 是命令式的，绕过 NixOS 声明式配置 — 推荐编辑 `/etc/nixos/`
- **需要编辑配置文件？** 编辑 `/etc/nixos/` 中对应模块（flake 布局下是 `flake.nix` 汇总的 `spec/`、`system/`、`home/` 等文件；不要假设一定有 `configuration.nix`），然后 rebuild
- **如何安装系统级软件包？** 在对应系统模块的 `environment.systemPackages` 中添加，然后 rebuild
- **非 store 目录里 `nix build`？** 必须加 `--no-link`：否则会在当前目录留下 `result` 软链；若命令经 root/sudo 执行，root 所有的软链会让 dsh preStart 的 chown 失败，导致后续数十代际服务启动失败。需要产物时在同一调用内把 store 路径复制出来。

## Nix Store 路径陷阱

Nix 将软件安装在 `/nix/store/<hash>-<name>-<version>` 中。写入到配置文件
（`.gitconfig`、`.bashrc`、systemd unit 等）的绝对 Nix store 路径在系统更新
或 `nix store gc` 后会立即失效。

### 典型场景：GitHub CLI 凭据助手

`gh auth setup-git` 会将 gh 的绝对路径写入 `~/.gitconfig`：

```
[credential "https://github.com"]
    helper = !/nix/store/pidh15...-gh-2.94.0/bin/.gh-wrapped auth git-credential
```

GC 回收旧 store 路径后，Git 无法调用凭据助手，回退到交互式终端提示。
非交互环境下直接失败，症状为：

```
fatal: could not read Username for 'https://github.com': terminal prompts disabled
```

### 通用修复模式

将硬编码的绝对路径替换为通过 `$PATH` 查找的命令名：

```bash
# 修复前（不稳定）
git config --global credential.https://github.com.helper \
  '!/nix/store/xxxx-gh-2.94.0/bin/.gh-wrapped auth git-credential'

# 修复后（持久）
git config --global credential.https://github.com.helper \
  '!gh auth git-credential'
```

> **规则**：任何写入配置文件的 Nix store 绝对路径都会成为定时炸弹。
> 优先使用裸命令名（依赖 `$PATH`）或指向 `/run/current-system/sw/bin/`
> 的符号链接（该路径在系统更新时由 NixOS 自动替换）。

### 识别方法

检查常见配置文件中是否包含 `/nix/store/` 路径：

```bash
grep -rn '/nix/store/' ~/.gitconfig ~/.bashrc ~/.zshrc ~/.config/ 2>/dev/null
```

### 其他常见案例

| 工具 | 陷阱 | 修复 |
|------|------|------|
| `pip install --user` | `~/.local/bin/` 中的脚本 shebang 指向 Nix store Python | 使用 `nix shell` 或虚拟环境，不要用 `pip install --user` |
| `gem install` | 同 pip，二进制 stub 指向特定 Ruby 版本 | 使用 nixpkgs 中的 Ruby 包或 `bundler` |
| `cargo install` | 二进制 hardcode 了构建时的 Nix store rpath | 使用 nixpkgs 中的 Rust 包或 `nix build` |
| systemd unit `ExecStart=` | 指向 `/nix/store/…` 的绝对路径 | 使用 `lib.getExe pkg` 或在 `$PATH` 中引用 |

## 密钥与 flake 组合：为什么必须放在仓库外

**Nix 只把 git 跟踪的文件拷进 store。** 这一条与"`/etc/nixos` 是 git 仓库"叠加后，
使密钥文件**没有留在仓库内的出路**：

| 做法 | 后果 |
|------|------|
| 提交密钥文件 | 密钥进入版本库（若仓库有 remote 则已泄露） |
| 加进 `.gitignore` | flake 求值**直接报错**——store 里拿不到该文件 |

```
error: Path 'credentials/config.nix' in the repository is not tracked by Git.
```

### 正确做法：仓库外 + `path:` input

把密钥放在仓库**之外**的普通目录（同样受 git 管理更好，但不进本仓库），
再用 `path:` input 引入：

```nix
# flake.nix
inputs = {
  nixos-secrets = { flake = false; url = "path:/home/<user>/.nixos-secrets"; };
};
```

```nix
# 消费侧模块——注意 `...` 并**不会**绑定该参数，必须显式列出
{ nixosSecrets, ... }:
{
  imports = [ "${nixosSecrets}/config.nix" ];
}
```

> ⚠️ **陷阱 1：`path:` input 被 `flake.lock` 锁定，内容改动不会自动生效。**
> `path:` 锁的是路径，但 Nix 仍按 lock 里的记录取内容。改了密钥文件后必须：
>
> ```bash
> nix flake update nixos-secrets
> ```
>
> （旧写法 `nix flake lock --update-input nixos-secrets` 已被上游标为弃用。）
> 否则新密钥不生效，表现为"改了配置却没变化"——极易误判为配置写错。

> ⚠️ **陷阱 2：`{ nixosSecrets, ... }` 中的 `...` 不绑定该参数。**
> 必须像上面那样**显式列出**所需 input；只写 `{ ... }` 会在引用时报
> `undefined variable`。

### 判据

- 任何**含凭据**的值（API key、token、session key、密码）→ 仓库外 + `path:` input
- 任何**不含凭据**的配置 → 正常入库
- 不要把"整份配置"移出仓库来图省事——只移出真正敏感的那部分



## 工具适配（DSH NixOS 模式）

本技能是泛用核心。在带内嵌适配层技能的 DSH 会话（NixOS模式 / 狐莉模式 / 掌灯模式）中，执行时优先加载并遵循：

| 适配技能 | 何时用 |
|---|---|
| `nixos-shell` | 执行 shell 命令：`nixos_shell(command=..., sudo=true, justification=...)`；不要把 `sudo` 直接写进命令字符串（非交互环境可能卡住，且不会走 root 守护）；rebuild 类命令仅在 `sudo: true` 时自动 detach |
| `nixos-cli` | 只读诊断：`nixos_cli(op="capabilities"/"system-status"/"generations"/"journal"/"audit-store-paths"/"apply-status")` |
| `nixos-apply` | 系统配置应用：`nixos_apply(stage="build")` 验证成功后再 `stage="switch"`（两阶段；带 justification） |

非工具环境按本技能里的普通 `sudo` / `nixos apply` / `nixos-rebuild` 命令执行。
