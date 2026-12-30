# ds-harness-remote（已废弃）

中文 | [English](../../en/deprecated/ds-harness-remote.md) | [日本語](../../ja/deprecated/ds-harness-remote.md) | [偽中国語](../../pcn/deprecated/ds-harness-remote.md)

[← 废弃项目索引](../../../DEPRECATED.md)

**状态**：已废弃（2026-12-30）
**原位置**：`packages/ds-harness-remote.nix` + `overlays/default.nix` + `flake.nix`
**现状**：包已删除；`/etc/nixos` 在 2026-11-28 起就不再引用它

## 它曾解决什么

dsh-go（Android）的 Host 侧插件：把本机 dsh 登记到 Relay Server，
客户端经 `Noise_IK_25519_ChaChaPoly_SHA256` 与它建立加密通道（0.6.8）。

## 为何可以废弃

`/etc/nixos` 早在 2026-11-28 就把它从插件列表里摘掉（那次换成了自己的
`dsh-webauthn-server`，dsh-go 暂时连不上）。现在 ajar 新套件又验通了，
远程访问有了自己的方案（VPS 上的 lodge + hatch + clicker）。

## 废弃后应如何配置

- 不需要任何配置；`pkgs.ds-harness-remote` 不再存在。
- dsh-go 暂时连不上 —— 这是 2026-11-28 就写明的代价。
