# 已废弃项目

中文 | [English](docs/DEPRECATED.en.md) | [日本語](docs/DEPRECATED.ja.md)  | [偽中国語](docs/DEPRECATED.pcn.md)

本文件是 NixKits 中**曾经维护、现已废弃**项目的**索引**。每个项目的详情
（它曾解决什么问题、为何可以废弃、废弃后应当怎么配置）见各自独立的说明文档。

废弃不等于无价值 —— 多数条目是因为**上游已内置等效能力**。记录下来是为了让后来者
不必重新踩坑，也便于在回归时快速定位历史决策。

## 列表

| 项目 | 上游状态（废弃原因） | 原位置 |
|------|------|--------|
| [comfyui-rocm 补丁项目](docs/zh/deprecated/comfyui-rocm.md) | 上游 comfyui-nix 0.34.0 已内置 ROCm 支持 | `modules/comfyui-rocm.nix` + 三个补丁 |
| [mcp-searxng 自建包](docs/zh/deprecated/mcp-searxng.md) | 上游 nixpkgs 已收录（2026-08-29，当前 2.6.0） | `packages/mcp-searxng.nix` + 三个构建工作流 |
| [nixkits-package-upstream 技能名](docs/zh/deprecated/nixkits-package-upstream.md) | 已被 `upstream-audit` 取代（2026-10-20 拆分：只读审计 + 本机私有提交层） | `skills/nixkits-package-upstream/` |
| [obs-bilibili-stream 自建包](docs/zh/deprecated/obs-bilibili-stream.md) | 上游 nixpkgs 已收录（PR #574725，2026-10-19 合并，10-20 进 `nixos-unstable`） | `packages/obs-bilibili-stream.nix` + 两个构建工作流 |
| [dsh-webauthn-host 插件](docs/zh/deprecated/dsh-webauthn-host.md) | ajar 新套件已验通（2026-12-30），远程访问改由它承担 | `packages/dsh-webauthn-host.nix` + overlay/flake |
| [ds-harness-remote 插件](docs/zh/deprecated/ds-harness-remote.md) | 2026-11-28 已从 /etc/nixos 移除；ajar 已验通 | `packages/ds-harness-remote.nix` + overlay/flake |
