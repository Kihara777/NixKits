---
name: nixos-apply
description: "nixos_apply 工具适配层（两阶段系统配置应用）：stage=build 同步验证、stage=switch 在瞬态单元里 detach 激活并用 nixos_cli op=apply-status 读回结局；核心配置、flake、分面与恢复知识见 nixos-modern-cli / nixos-specialisation-tuning / recover-nixos-config。"
---

# nixos_apply — 工具适配层（两阶段配置应用）

`nixos_apply` 只负责「先把配置构建成功，再切换」这条契约；NixOS 配置本体仍在泛用技能里：

| 泛用技能（核心本体） | 与本工具配合的部分 |
|---|---|
| `nixos-modern-cli` | flake.lock 约定、现代 Nix 命令、`--no-link`、store 路径陷阱——改配置前先加载它 |
| `nixos-specialisation-tuning` | 分面设计/引导器/热切换（`nixos-rebuild test --store-path`）不属于 nixos_apply 的 build+switch；按该技能执行并用 `nixos_cli` 验证 |
| `recover-nixos-config` | 配置改坏/误删 `/etc/nixos` 时先按它恢复；恢复后用 `nixos_apply stage=build` 重新验证再 switch |

## 两阶段契约

1. **`stage=build`（默认，同步）**：执行 `nixos build`，**不碰运行中的系统**；失败就明确失败，坏配置不会被激活。可传 `flakeDir`（默认 `/etc/nixos`）与 `timeoutMs`（构建设置上限内）。返回里看 `ok`、`exitCode`、`stderrTail`、状态文件路径与提示。
2. **`stage=switch`（激活，detached）**：`justification` **必填**（一句话说明为什么需要这次激活）。激活在瞬态 systemd 单元里运行（激活会重启 dsh，普通调用会被杀），工具立即返回单元名与状态文件路径 `/run/nixos-apply/<unit>.status`。
   - **没有成功 build 就不许 switch**：工具会检查「同一 `flakeDir` 最近一次 build 是否 exit 0」，否则拒绝；不要试图用别的工具绕过这条契约。
   - switch 返回只是**交接成功**，不是激活成功；必须用 `nixos_cli op=apply-status` 读到 `done … exit=N`，再用 `nixos_cli op=generations` 确认新代是当前代、`op=system-status` / `op=journal` 确认失败单元。
   - 交接成功时工具会写续跑标记（结果带 `resumeArmed` / `resumeMarker` 以及 `peerResumeMarkers` / `peerResumeErrors`）：调用会话若为普通会话，重启后会自动收到 apply 专用的中文继续消息（要求先读 apply-status / generations 再接着做）；其它正在运行（status=running）的普通会话也各写一份对端标记，重启后收到说明「另一个会话发起了 `nixos_apply` 切换」的中文执行请求（含触发会话 id、unit、状态文件、flake 目录，以及副作用检查提醒）。此外，switch 交接成功后到 dsh 真正重启前的窗口内（默认每 500ms 重新枚举、持续 10 分钟）还会持续为后进入 running 的普通会话补写对端标记，所以交接之后才开始新回合的会话也会被续跑；窗口到期或插件卸载即停。回合已正常结束或之后另有新回合则不会续跑；subagent 会话不写标记。

## 操作顺序

1. 加载泛用技能，改好 `/etc/nixos`（需要时更新 flake.lock；不要手写 `/nix/store/` 绝对路径）。
2. `nixos_apply(stage="build", flakeDir="/etc/nixos")` → 读到退出码 0 才继续；失败按 `stderrTail` 修配置后重试。
3. `nixos_apply(stage="switch", flakeDir="/etc/nixos", justification="…")` → 记下 `unit` 与状态文件。
4. `nixos_cli(op="apply-status", …)` 直到不是 `running`；`exit=0` 后再 `nixos_cli(op="generations")`、`op="system-status"`；失败读 `journal` 或回滚。
5. 若激活导致重启/会话中断：重启后先 `nixos_cli(op="generations")` + `op="apply-status"` + `journal` 看真实结局，再决定重试或回到上一代（自动续跑消息也会先要求这一步）。

## 反例与陷阱

- 直接用 `nixos_shell(sudo=true)` 跑裸 `nixos-rebuild switch` 替代 `nixos_apply`（虽然会被自动分离，但没有「build 失败不许 switch」的保证；系统配置应用优先 `nixos_apply`）。
- build 失败仍然 switch，或换一个 `flakeDir` 绕过最近 build 的检查。
- 把 `stage=switch` 的立即返回当成功，不读 `apply-status` / `generations`。
- 以为重启后续跑是「从上次继续」的保证：续跑只在普通会话最后回合被打断时发生；交接失败、subagent 会话、回合已正常结束都不会续跑。
- 等 `unit` 的进程退出再判成败：激活重启 dsh 时进程/连接会断，结果只能读状态文件。
- 用 `nixos_apply` 做 `nixos-rebuild test --store-path` 的分面热切换：那不是 build+switch 契约，按 `nixos-specialisation-tuning` 的流程走。
- 忘记 `justification` 或写空话：它是给用户的理由，不是形式字段。
