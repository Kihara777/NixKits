---
name: nixos-cli
description: "nixos_cli 工具适配层（只读 NixOS 诊断）：capabilities / system-status / generations / journal / audit-store-paths / apply-status 的用法、参数边界与判读；核心 NixOS 规则仍由泛用技能 nixos-modern-cli / nixos-garbage-cleanup / nixos-specialisation-tuning 分发。"
---

# nixos_cli — 工具适配层（只读诊断）

`nixos_cli` 只做**只读诊断**，不修改系统。NixOS 运维本体在泛用技能里，按需加载：

| 泛用技能（核心本体） | 这里只负责用 nixos_cli 取数/验证的部分 |
|---|---|
| `nixos-modern-cli` | 现代/传统命令选择、store 路径陷阱、flake 与维护规则；用 `op=capabilities` 探测后决定命令 |
| `nixos-garbage-cleanup` | 清理前的世代/可回收盘点（`generations`、`system-status`）与清理后验证 |
| `nixos-specialisation-tuning` | 分面/世代切换后的 `generations`、`apply-status`、`journal` 判读 |

## op 速查

| op | 用途 | 参数/边界 |
|---|---|---|
| `capabilities` | 探测 nixos / nix-command / 解析到的 shell / sudo 守护；输出推荐 rebuild 命令与传统→现代对照 | 无必填参数；决策前先跑 |
| `system-status` | `systemctl is-system-running` + 失败单元列表 | 只读；切面/重建后先看它 |
| `generations` | 系统 profile 代际（新→旧），含当前代与总数 | `limit` 默认 20、上限 200；用来验证 switch/重建是否落到新代 |
| `journal` | 指定 unit 的日志尾部；`*`/`%` 通配，尾随 `@` 自动补 `*` 匹配模板全部实例 | `unit` **必填**；`lines` 默认 50、上限 500；适合读 `nixkits-rebuild-<id>`、`dsh`、失败 unit |
| `audit-store-paths` | 扫 `~/.gitconfig` / `~/.bashrc` / `~/.zshrc` / `~/.profile` 里的 `/nix/store/` 绝对路径（GC 后失效风险），检查 git 凭据助手形式并给修复规则 | 只读审计；修复动作交给 `nixos_shell` 并先交互式确认 |
| `apply-status` | 读 `nixos_apply` 的状态文件：build 记录在 `$DSH_HOME/nixos-apply/*.status`，switch 瞬态单元在 `/run/nixos-apply/<unit>.status`（`running …` / `done … exit=N`） | `nixos_apply` 返回后必须读它才能判成败（`unit` 字段是单元名） |

公共参数：`op` 必填；`workdir`（默认会话工作区）与 `timeoutMs`（受插件配置上限约束）。

## 使用顺序与判读

1. **动作前**：`capabilities`（选现代命令）→ `system-status`（有无失败单元）→ `generations`（当前代）。
2. **重建/切换后**：`generations` 看是否出现新代且是当前代；`apply-status` 看是否 `done … exit=0`；失败时 `journal unit=<失败 unit>` 读尾部；必要时 `system-status`。
3. **分面热切换后**：`test --store-path` 不写 profile 世代，改用 `/run/current-system` 指向、`op=journal`（`switch-face-finalize` / dsh）与 `op=system-status` 验证目标面与网络闸门；分面细节见 `nixos-specialisation-tuning`。
4. **清理盘点**：`generations`（哪些代仍活）+ `system-status`；`nix-collect-garbage --dry-run` 仍用 `nixos_shell` 跑（它不是 nixos_cli 的 op）；清理流程见 `nixos-garbage-cleanup`。

## 边界与反例

- **只读**：`system-status`/`journal` 能看就不提权；`nix store gc`、`nix store optimise`、`nixos-rebuild`、`systemctl restart` 等变更操作一律用 `nixos_shell(sudo=true, justification=...)` 或 `nixos_apply`。
- `journal` 的 `unit` 是必填的；不要期待它默认返回全系统日志。
- `generations` 的 `limit` 有上限 200；翻旧代需要分页/收紧范围，不能假装看到了全部。
- 把 `nixos_apply` 返回的 `unit` 当成功、却不读 `apply-status` / `generations` → 误报。
- 看到 `audit-store-paths` 的 `/nix/store/` 命中，先按 `nixos-modern-cli` 的 store 路径陷阱解释，再决定是否修；不要直接批量替换。
- 把 `nixos_cli` 当 shell 用：它没有任意命令执行能力，也不该被拿来绕过 `nixos_shell` 的门控。
