---
name: nixos-shell
description: "nixos_shell 工具适配层：何时以及如何用 nixos_shell（PATH 注入、tools 自动引导、sudo 守护 + justification、后台 job、超时与输出溢出、rebuild 自动分离），以及它和泛用技能 nixos-modern-cli / nixos-garbage-cleanup / nixos-specialisation-tuning / recover-nixos-config 的分工。"
---

# nixos_shell — 工具适配层

本技能只讲**怎么驱动 `nixos_shell`**；NixOS 运维知识的本体仍由泛用技能照常分发，按任务加载：

| 泛用技能（核心本体） | 在 nixos_shell 下的用法 |
|---|---|
| `nixos-modern-cli` | 现代 CLI 对照、PATH/工具引导、POSIX 工具包映射、store 路径与 flake 约定 |
| `nixos-garbage-cleanup` | 清理流程（盘点 → `ask_user_question` → 确认 → 执行 → 报告）；其中 `journalctl --vacuum-size`、`nix-collect-garbage` 等变更命令在本会话用 `nixos_shell(sudo=true, justification=...)` 执行 |
| `nixos-specialisation-tuning` | 分面热切换仍走 `nixos-rebuild test --store-path`（由 nixos_shell 自动 detach）或系统配置用 `nixos_apply`；分面设计与引导器细节加载该技能 |
| `recover-nixos-config` | 误删 `/etc/nixos` 的恢复步骤加载该技能；恢复后的写操作/重建经 `nixos_shell` / `nixos_apply` 执行 |

## 何时使用

- 在 NixOS 宿主上执行 shell 命令时，**优先 `nixos_shell`，不要绕过它去用普通 bash**：它优先按 PATH 解析 bash、失败时回退 Nix store shell（修复 `spawn bash ENOENT`），并向每个子进程注入完整 NixOS PATH。
- 需要临时 POSIX 工具、Nix 命令或带工具引导的命令时。
- 需要 root 的变更性操作（`nix store gc/optimise`、清理、`nixos-rebuild` 等）时，经 `sudo: true` 走外部 sudo 守护。
- 预计会跑很久的命令（重建、长转录/构建）用 `run_in_background: true`。

## 参数速查

| 参数 | 要点 |
|---|---|
| `command` | 要执行的 shell 命令（必填） |
| `tools` | 可选额外 POSIX 工具：短名白名单（python3、grep、jq、git、ripgrep、rsync 等）或 `pkg:<nixpkgs attr>`。**通常不必手填**：命令报 `command not found` 时工具会按构建期 shell 索引自动 bootstrap，结果里的 `bootstrap` 会说明装了什么；超大闭包（>300 MB）或本机 store 没有的包需 `allowHeavy: true` |
| `workdir` / `timeoutMs` / `env` | 工作目录 / 超时（受插件配置上限约束）/ 追加环境变量（合并在注入的 PATH 上） |
| `run_in_background` | 立刻返回 job id；用 `job_output` 读增量输出、`job_kill` 停止。`sudo: true` 后台任务受 sudo 守护单请求上限（6 小时）约束。**重建激活会重启 dsh，进程内 job 记录会被清空**——之后要用 `nixos_cli op=journal` / `op=generations` / `op=apply-status` 验证结果，不能靠 job 记录判定成败 |
| `sudo` / `justification` | `sudo: true` 将请求路由至外部 root 执行器（`nixkits-sudo@.service`），`justification` **必填**，一句话说明为什么这条命令需要 root，结果会回显它 |

## 行为与陷阱

- **`nixos-rebuild` / `nixos apply` / `systemctl restart dsh`（`sudo: true`）会被自动分离**：工具识别后放进 `systemd-run --collect` 瞬态单元执行，调用立刻返回 `detached: true` + `detachedUnit`，`exitCode` 为 `null`。**交接成功 ≠ 构建/切换成功**：进度看 `nixos_cli op=journal unit=nixkits-rebuild-<id>`，结局看 `nixos_cli op=generations` 或 `op=apply-status`。
- 系统配置变更优先用 **`nixos_apply`**（两阶段：build 先验，switch 后 detach 激活）；`nixos_apply` 专管这条契约，不要在这里手写等效的同步 rebuild。
- 非 store 目录里跑 `nix build` 必须加 `--no-link`：否则会在当前目录留下 `result` 软链；若该命令经 `sudo` 以 root 执行，root 拥有的软链会让 dsh 启动时的 preStart chown 失败（历史事故：数十代际启动失败）。`nix shell` 不生成软链。
- 配置里不要写 `/nix/store/` 绝对路径（GC 后失效）；用裸命令名或 `/run/current-system/sw/bin` 稳定链接，可用 `nixos_cli op=audit-store-paths` 审计。
- 失败要显式：先看 exit code、`timedOut`、`stdoutTruncated` 与溢出文件路径；`nixos_shell` 返回超时/截断不是空输出，不要当成成功。

## 反例

- 在 NixOS 上绕开 `nixos_shell` 用普通 bash，然后抱怨 `python3`/`jq`/`git` 找不到。
- `sudo: true` 却不给 `justification`，或把不需要 root 的只读命令也提权。
- 把 `detachedUnit` 返回当成 rebuild 成功，不去 `nixos_cli` 验证。
- 在 `/home/...` 下 `sudo nixos_shell("nix build ...")` 不加 `--no-link`。
- 把 `nix store optimise` 当 GC，或删了 NixOS 世代却不 `nix-collect-garbage` 就宣称释放空间（详见 `nixos-garbage-cleanup`）。
