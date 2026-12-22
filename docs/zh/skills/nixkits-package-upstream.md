# nixkits-package-upstream (Skill)

中文 | [English](../../en/skills/nixkits-package-upstream.md) | [日本語](../../ja/skills/nixkits-package-upstream.md)  | [偽中国語](../../pcn/skills/nixkits-package-upstream.md)

> NixKits 的 nixpkgs 上游贡献适配层（只读审计）：可行性台账、许可缺口处置、四语同步与自检登记；写操作不在本层。

## 基本信息

| 项目 | 值 |
|------|-----|
| 类型 | Coding Agent Skill |
| 路径 | `skills/nixkits-package-upstream/SKILL.md` |
| 依赖 | [`upstream-audit`](upstream-audit.md)（通用方法） |

## 功能

- **可行性台账**：各上游候选包「能不能提、为什么」的现状（取证基线 nixpkgs master `78f093ad1`，`dsh`/`obs-bilibili-stream` 已按 2026-12-22 更新）
- **三条最容易踩的**：`mcp-searxng` 已在 nixpkgs 里、`dsh` 在 nixpkgs 里叫
  `deepseek-harness`（2026-12-22 核实已收录）、`kitsfmt` 的上游仓 404
- **过期自述的更正**：本仓写过「nixpkgs 已不再提供 ruyi 包」，实际是从未有过
- **许可依据**：优先在**取源的产物**里找源文件头的 SPDX 与清单字段；「没有 LICENSE 文件」不等于「没有许可」
- **dry-run 落点**：`upstream/<包名>/`，不落 `/tmp`
- **登记与同步**：四语 README 索引 + 四语技能文档页（含语言切换器）+ 维护日志 + 自检项数

## 使用

由 AI 助手在 NixKits 仓库里执行上游贡献时激活，**在通用技能之后读**。

其余仓库特有的环节（`flake.lock` 不提交、`git fetch origin` 对齐远端、
跨语言文件整组提交、pcn 不得出现非日文字形）沿用 `AGENTS.md` 与既有技能。
