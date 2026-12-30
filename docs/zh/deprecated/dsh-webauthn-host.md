# dsh-webauthn-host（已废弃）

中文 | [English](../../en/deprecated/dsh-webauthn-host.md) | [日本語](../../ja/deprecated/dsh-webauthn-host.md) | [偽中国語](../../pcn/deprecated/dsh-webauthn-host.md)

[← 废弃项目索引](../../../DEPRECATED.md)

**状态**：已废弃（2026-12-30）
**原位置**：`packages/dsh-webauthn-host.nix` + `overlays/default.nix` + `flake.nix`
**现状**：包与引用已删除；`/etc/nixos` 的 passkey 插件与 passkeyProxy 也已移除

## 它曾解决什么

安全密钥（WebAuthn）设备绑定：Host 侧挂 `/api/passkey` 与 `/api/passkey-bind`
两条路由，Web 侧在侧栏底部加一个入口。凭据库在
`/home/kix/.dsh/passkey-credentials.json`。

## 为何可以废弃

**ajar 新套件已在 VPS 上验通**（2026-12-30：连续三次 `ready=complete`、
`title=DeepSeek Harness`）。远程访问改由 ajar 承担（主机确认 + 客户端钥匙 +
通道绑定），不再需要 WebAuthn 作为远程访问的另一套。

## 废弃后应如何配置

- 删除 `/etc/nixos/system/software/dsh.nix` 里的 `passkeyProxy.port = 8899;`
  与 `{ package = pkgs.dsh-webauthn-host; id = "passkey"; ... }` 插件块。
- 不再需要 `pkgs.dsh-webauthn-host`（包已删）。
- 注意：2026-12-30 的改动**没有执行系统重建**（按当时约束），生效要等下次 rebuild。
