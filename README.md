# NixKits

[![CI](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/Kihara777/NixKits/gh-pages/ci-status.json)](https://github.com/Kihara777/NixKits/actions) [![Cache](https://img.shields.io/badge/cache-cachix-blue)](https://app.cachix.org/cache/nixkits) [![NixOS](https://img.shields.io/badge/NixOS-unstable-blue?logo=nixos)](https://nixos.org)

中文 | [English](docs/README.en.md) | [日本語](docs/README.ja.md)  | [偽中国語](docs/README.pcn.md)

NixKits — 软件、补丁、NixOS 模块与 AI 编码助手的技能合集。

## 添加

```nix
# 远程
inputs.nixkits.url = "github:Kihara777/NixKits";

# 本地
inputs.nixkits.url = "git+file:///path/to/NixKits";
```

> **二进制缓存**：flake 已通过 `nixConfig` 自动声明。直接使用 flake input 时 Nix 自动提示。手动：`cachix use nixkits`。
>
## 软件

平台支持分两类：多数包声明 `lib.platforms.all`（不限平台），受上游二进制或模块约束的包（`codewhale`、`godot-ai`、`rea`）限定为 Linux。另受各包构建架构影响，具体请查看各包文档中的构建徽章。

| 软件 | 说明 | 文档 |
|---|------|------|
| bili-agent | 为 AI 代理设计的 B 站 CLI（`bili`：每条命令一个 JSON、零交互） | [docs/zh/bili-agent.md](docs/zh/bili-agent.md) |
| blender-mcp | Blender 的 MCP Server（自然语言控制 Blender） | [docs/zh/blender-mcp.md](docs/zh/blender-mcp.md) |
| codewhale | DeepSeek V4 终端编码代理 | [docs/zh/codewhale.md](docs/zh/codewhale.md) |
| dsh | DeepSeek Harness（DSH）— 万物皆插件 | [docs/zh/dsh.md](docs/zh/dsh.md) |
| dsh-alpha | DeepSeek Harness（DSH）— alpha 开发通道（0.4.0-rc.1） | [docs/zh/dsh.md](docs/zh/dsh.md) |
| godot-ai | Godot 引擎的 MCP Server 与 AI 工具 | [docs/zh/godot-ai.md](docs/zh/godot-ai.md) |
| kitsfmt | Nix 格式化器（AST 排序 + Best-Practice 自动修正） | [docs/zh/kitsfmt.md](docs/zh/kitsfmt.md) |
| opencode-telegram | OpenCode 的 Telegram Bot 客户端 | [docs/zh/opencode-telegram.md](docs/zh/opencode-telegram.md) |
| rea | 逆向工程 CLI + MCP 服务——用 agent 从应用行为一直下探到原生二进制（静态分析不需要外部引擎） | [docs/zh/rea.md](docs/zh/rea.md) |
| ruyi | RuyiSDK 包管理器（RISC-V 开发工具）<br>stable 0.54.0 · beta 0.55.0-beta.20261120 · alpha 0.56.0-alpha.20261123 | [docs/zh/ruyi.md](docs/zh/ruyi.md) |

## 插件

DeepSeek Harness（DSH）组件与软件独立展示（挂载方式见 [docs/zh/dsh.md](docs/zh/dsh.md)）：

| 插件 | 说明 | 文档 |
|------|------|------|
| dsh-nixos-shell | NixOS 场景能力整合（`nixos_shell` 执行器 / 工具引导 / sudo 守护路由、`nixos_cli` 只读诊断、`nixos_apply` 两阶段配置应用，并为三个自有工具内嵌工具适配层技能） | [docs/zh/dsh-nixos-shell.md](docs/zh/dsh-nixos-shell.md) |
| dsh-api-balance | API 用量余额——webui 用量圆圈（发送按钮左侧）添加「用量 / 余额」标签切换，展示账户余额、当日 / 当月 / 30 日消耗与图表；平台令牌默认从本机浏览器登录态自动扫描获取（手动连接回退）。**已迁出为[独立仓库](https://github.com/Kihara777/dsh-api-balance)，本仓保留薄封装包（稳定版锁 npm、unstable 从 main 构建）以提供声明式安装** | [docs/zh/dsh-api-balance.md](docs/zh/dsh-api-balance.md) |
| dsh-gemini-api | Gemini 多模态委派——经用户同意后把文本/图片/音频/视频/PDF 的理解与图像/视频/音乐生成、3D（Gemini 子代理 + Blender）交给 Google Gemini / AI Studio。**已迁出为[独立仓库](https://github.com/Kihara777/dsh-gemini-api)，本仓保留薄封装包以提供声明式安装** | [docs/zh/dsh-gemini-api.md](docs/zh/dsh-gemini-api.md) |
| dsh-linghu | DSH 插件「玲狐」：通过共享 linghud 服务控制口袋玲珑（Linglong Host）——与 linghu-qt 页面一一对应的信息/配置/测试三类工具、玲狐小姐本地助手、玲珑检测与远程连接（socket / TCP / SSH 隧道）、内嵌技能。**源在[独立仓库](https://github.com/Kihara777/msfox-linghu)，本仓保留薄封装包** | [dsh-plugin](https://github.com/Kihara777/msfox-linghu/tree/main/dsh-plugin) |

> **DSH 插件索引**：NixKits 的 DSH 插件以 format 1 索引接入 DSH 发现页：<https://kihara777.github.io/NixKits/index.json>（源文件 `site/index.json`，gh-pages 自动发布）。当前收录可直接安装的 bundle：`@kihara777/dsh-api-balance`、`@kihara777/dsh-gemini-api`、`@kihara777/dsh-linghu` 与 `@kihara777/dsh-preset-news-three-elements`（新闻三要素模式的 bundle 形态）；`dsh-nixos-shell` 等仅由 NixOS 模块注入的插件不在索引中。

## 模式

Agent 预设（会话形态）与插件同级，各自独立文档：

| 模式 | id | 说明 | 分发方式 | 文档 |
|------|-----|------|---------|------|
| NixOS模式 | `nixos` | 初始化校验 NixOS 宿主（非 NixOS 拒绝一切请求）；加载 `nixos_shell`/`nixos_cli`/`nixos_apply`、三个内嵌工具适配技能与 NixOS 开发提示词 | dsh-nixos-shell 包内，patch 行 | [docs/zh/modes/nixos.md](docs/zh/modes/nixos.md) |
| 狐莉模式 | `fuli` | 派生自 NixOS模式；**下放社区的能力边界**——注入维护/文档/更新检查/上游贡献/自我维护技能与分层维护工作流，并用 `rea-mcp` 在本会话内桥接 REA 的 MCP 服务（全量约 207 个 `mcp__rea__*` 工具，只对本会话可见） | dsh-nixos-shell 包内，patch 行 | [docs/zh/modes/fuli.md](docs/zh/modes/fuli.md) |
| 新闻三要素模式 | `news-three-elements` | 派生自极简模式的**只读**创作模式：「新闻三要素」= 三位必须到齐的主角；素材优先（接不回来才拒）、素材共创先检索再改写（无检索即退稿）、在线抓取技能包、开场问答三选一、非简体中文一律拒绝 | **独立包** `dsh-preset-news-three-elements`（亦可经插件索引作为 bundle 安装） | [docs/zh/modes/news-three-elements.md](docs/zh/modes/news-three-elements.md) |

> 前两个（NixOS模式 / 狐莉模式）随 dsh-nixos-shell 包分发：`nixkits.dsh.presets.nixosMode` / `.fuliMode` 各把一份 `preset.patch.yml` 作为一条 patch 行并进 profile 的 `cordis.patch.yml`（dsh 0.2.0 起**不再复制目录**）；新闻三要素模式由独立包 `dsh-preset-news-three-elements` 分发，`nixkits.dsh.presets.newsThreeElements` 把它的 `share/dsh-agent-presets/news-three-elements` 组装到 `$DSH_HOME/.agent-presets/`，供该 patch 行的相对路径引用。详见 [docs/zh/dsh.md](docs/zh/dsh.md) 的「模式」章节。

## 开发

提供 `nix develop` 即用环境。首先添加 registry：
```bash
nix registry add nixkits github:Kihara777/NixKits
```

| 环境 | 命令 | 文档 |
|------|------|------|
| opencode | `nix develop nixkits#opencode` | [docs/zh/opencode-devshell.md](docs/zh/opencode-devshell.md) |
| ruyi<br>ruyi-beta<br>ruyi-alpha | `nix develop nixkits#ruyi`<br>`nix develop nixkits#ruyi-beta`<br>`nix develop nixkits#ruyi-alpha` | [docs/zh/ruyi-devshell.md](docs/zh/ruyi-devshell.md) |

## 补丁

独立 overlay，不包含在 `default` 内：

| 补丁 | 说明 | 文档 |
|------|------|------|
| rcc-fix | 修补 asusctl 的二合一设备体验 | [docs/zh/rcc-fix.md](docs/zh/rcc-fix.md) |
| asusd-pd-profile | 按供电类型选择平台档位（区分 USB-C PD 与原生 AC） | [docs/zh/asusd-pd-profile.md](docs/zh/asusd-pd-profile.md) |
| asusd-thermal-guard | 温度看门狗：过热时自动降档，冷却后恢复 | [docs/zh/asusd-thermal-guard.md](docs/zh/asusd-thermal-guard.md) |
| comfyui | ComfyUI 的 ROCm 集成（GFX override / 设备权限 / 内核参数） | [docs/zh/comfyui.md](docs/zh/comfyui.md) |
| efl-cross-fix | 修复 efl 交叉编译代码生成器缺失 | [docs/zh/efl-cross-fix.md](docs/zh/efl-cross-fix.md) |
| breeze-black | Plasma 6 高对比度 Breeze Black 无障碍主题 | [docs/zh/breeze-black.md](docs/zh/breeze-black.md) |
| codewhale-sudo | overlay — 恢复 codewhale v0.9.0 起被阻止的 sudo 功能（ptrace 拦截器） | [docs/zh/codewhale-sudo.md](docs/zh/codewhale-sudo.md) |

> ⚠️ 补丁均为 overlay，修改上游 nixpkgs 包而非独立构建，不在二进制缓存中。


## 技能

供 AI 编码助手使用的技能：

> 本项目的技能主要面向中文用户和中国开源模型，所有 SKILL.md 均使用中文编写。

> ⚠️ **Claude Code** 已从 nixkits-skills 安装目标中移除。该软件实施了基于用户数据的国籍判断逻辑，跨越了安全模型边界。详见 [nixkits-skills 文档](docs/zh/skills/nixkits-skills.md)。

| 技能 | 说明 | 文档 |
|------|------|------|
| news-three-elements | 以真实通讯社格式编造俄式快讯——「新闻三要素」指巴兰尼科夫、尤丁采夫、布亚诺夫三位必须到齐的主角（游戏机制梗 + 素材优先的拒绝服务话术） | [docs/zh/skills/news-three-elements.md](docs/zh/skills/news-three-elements.md) |
| nix-flake-update-check | **通用**：检查任意 nix flake 仓库的上游软件更新并升级（包型分流 hash 流程 / flake.lock / 补丁内版本 / nixpkgs 漂移陷阱） | [docs/zh/skills/nix-flake-update-check.md](docs/zh/skills/nix-flake-update-check.md) |
| nixkits-check-updates | NixKits 更新适配层：四语文档、插件清单、维护日志、历史事故教训（依赖 nix-flake-update-check） | [docs/zh/skills/nixkits-check-updates.md](docs/zh/skills/nixkits-check-updates.md) |
| nixkits-package-upstream | NixKits 上游贡献适配层（只读）：可行性台账、许可缺口处置、四语同步（依赖 upstream-audit） | [docs/zh/skills/nixkits-package-upstream.md](docs/zh/skills/nixkits-package-upstream.md) |
| nixkits-dsh-plugin-release | NixKits DSH 插件发布审计（只读）：测试/WCAG/打包/tag/npm/Release/索引/本地部署就绪度与阻塞项 | [docs/zh/skills/nixkits-dsh-plugin-release.md](docs/zh/skills/nixkits-dsh-plugin-release.md) |
| nixkits-skills | NixKits 技能安装器（本地/在线） | [docs/zh/skills/nixkits-skills.md](docs/zh/skills/nixkits-skills.md) |
| upstream-audit | **通用**：把自建软件包提交到上游 nixpkgs（评估 → 审计 → dry-run → 实操；含 AI 贡献政策与 by-name 要求） | [docs/zh/skills/upstream-audit.md](docs/zh/skills/upstream-audit.md) |
| nixos-modern-cli | NixOS 现代 CLI 操作指南（面向 AI 模型） | [docs/zh/skills/nixos-modern-cli.md](docs/zh/skills/nixos-modern-cli.md) |
| agent-self-maintenance | Agent 自我维护的六个机制：日记闸门、开局对账、事实核查、自我观察、自检收据、长任务结局（stay-or-not） | [docs/zh/skills/agent-self-maintenance.md](docs/zh/skills/agent-self-maintenance.md) |
| nix-packaging | 从零打包：四层验收、按来源分流、hash 两段式、本仓约定与陷阱 | [docs/zh/skills/nix-packaging.md](docs/zh/skills/nix-packaging.md) |
| recover-nixos-config | 从 Nix store 恢复误删的 /etc/nixos 配置 | [docs/zh/skills/recover-nixos-config.md](docs/zh/skills/recover-nixos-config.md) |
| translate-pseudocn | 偽中国語翻译（日语假名剥离 + 语序转换） | [docs/zh/skills/translate-pseudocn.md](docs/zh/skills/translate-pseudocn.md) |
| write-maintenance-log | 按 NixKits 规范撰写维护日志（软件更新 + 错误修复） | [docs/zh/skills/write-maintenance-log.md](docs/zh/skills/write-maintenance-log.md) |
| write-project-docs | 按 NixKits 风格为任意项目编写多语言文档系统 | [docs/zh/skills/write-project-docs.md](docs/zh/skills/write-project-docs.md) |
| nixos-specialisation-tuning | 设计 NixOS specialisation 分面并在统一内存设备上调优 llama.cpp | [docs/zh/skills/nixos-specialisation-tuning.md](docs/zh/skills/nixos-specialisation-tuning.md) |
| nixos-garbage-cleanup | NixOS 垃圾清理：默认关键词交互式盘点/多选/确认/详尽报告；默认关键词前加「模拟/只读/测试」或 `dey-run` 走只读预演 | [docs/zh/skills/nixos-garbage-cleanup.md](docs/zh/skills/nixos-garbage-cleanup.md) |
| llama-cpp-performance-tuning | llama.cpp 本地推理性能调优：prefill/decode/并发三瓶颈、参数实测、MTP 甜点、带宽账与并发吞吐 | [docs/zh/skills/llama-cpp-performance-tuning.md](docs/zh/skills/llama-cpp-performance-tuning.md) |

## 已废弃

曾经维护、现已废弃的项目（含废弃原因与替代做法）见 [DEPRECATED.md](DEPRECATED.md)。

## 作者

- **狐莉 (キツのり)** — 创建和维护
- **小爪 (キツのめ)** — 设计、开发 feat. DeepSeek V4.1 Flash
- **小小爪 (キツのめ)** — 硬件推理基础设施 feat. llama-cpp-rocm: DeepSeek-V4-Flash-Vision-Exp (UD-IQ3_S)

> [!NOTE]
> 关于 DeepSeek Harness (DSH) 生态 —— 小爪与小小爪使用 dsh-nixos-shell 插件，以及 NixOS模式 / 狐莉模式 Agent 预设武装了自己☆

## 许可

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](https://github.com/the-shop/mitnc/blob/v1.1/LICENSE)

[MITNC-1.1](LICENSE)（MIT + No Capture License）

安全政策（含**已评估的外部报告清单**——误报不再重复受理）见 [`SECURITY.md`](SECURITY.md)。
