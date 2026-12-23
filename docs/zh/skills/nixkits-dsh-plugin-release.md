# nixkits-dsh-plugin-release (Skill)

中文 | [English](../../en/skills/nixkits-dsh-plugin-release.md) | [日本語](../../ja/skills/nixkits-dsh-plugin-release.md)  | [偽中国語](../../pcn/skills/nixkits-dsh-plugin-release.md)

> NixKits 的 DSH 插件发布审计（只读）：核对版本、测试、WCAG、打包、tag / release 分支、npm、GitHub Release、NixKits 同步与本地部署；输出可发 / 不可发结论。写操作不在本层。

## 基本信息

| 项目 | 值 |
|------|-----|
| 类型 | Coding Agent Skill |
| 路径 | `skills/nixkits-dsh-plugin-release/SKILL.md` |
| 分发 | 随 `skills/` 树嵌入；狐莉模式 `maintenance-skills` 默认注册（不在排除表） |
| 写操作 | **不包含**（实际发布属于掌灯模式私有发布适配层） |

## 功能

- **先量现状**：`git fetch` / 状态 / HEAD 与 origin/main / 上一版 tag 之后的提交清单
- **版本与元数据**：`package.json`、`package-lock.json`、`engines`、`peerDependencies`
- **测试与制品**：`npm test`、WCAG 报告哈希、`npm pack`、`publish --dry-run`、临时目录默认安装、`npm audit`
- **tag / release 分支**：annotated tag 解引用与 release 分支必须指向最终提交；落后即阻塞
- **文档与事实核对**：四语版本引用、公开描述不含私有本地内容、平台中立、验证记录与实际范围一致
- **NixKits 侧**：稳定包 version/URL/hash、不稳定包 rev、`site/index.json`、gh-pages、四语文档
- **外部通道**：npm `dist-tags`、GitHub Release、issue 状态
- **本地部署证据**：激活状态 `done exit=0`、世代、`ExecMainStartTimestamp`、`/run/dsh/current`、运行插件版本
- **输出**：可发 / 不可发 / 有条件结论，阻塞项、非阻塞建议、需用户拍板的问题、翻脸条件

## 使用

在考虑发布一个 DSH 插件（尤其是 NixKits 链路）时加载。**只读到报告为止**：不 commit / push、
不改 tag、不 npm publish、不建 Release、不改 NixKits 包和本地部署。

实际发布使用掌灯模式的私有发布适配层（交互式提问 + 发布报告 + 真正发布流程）。
