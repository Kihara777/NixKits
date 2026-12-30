# dsh-webauthn-host（既廃止）

[中文](../../zh/deprecated/dsh-webauthn-host.md) | [English](../../en/deprecated/dsh-webauthn-host.md) | [日本語](../../ja/deprecated/dsh-webauthn-host.md) | 偽中国語

[← 廃止工程索引](../../../DEPRECATED.md)

**状態**：既廃止（2026-12-30）
**旧位置**：`packages/dsh-webauthn-host.nix` + `overlays/default.nix` + `flake.nix`
**現状**：包 参照 削除済。`/etc/nixos` 之 passkey 插件 与 passkeyProxy 也 削除

## 曾 何 解決

WebAuthn デバイス 結合：Host 側 `/api/passkey` 与 `/api/passkey-bind` 二 経路、
Web 側 側欄 下端 入口。資格情報 `/home/kix/.dsh/passkey-credentials.json`。

## 何故 廃止 可能

**ajar 新套件 VPS 上 検証済**（2026-12-30：3 回連続 `ready=complete`、
`title=DeepSeek Harness`）。遠隔接続 ハ ajar 担当（主机確認 + 客户端鍵 + 通道結合）。
WebAuthn 別系統 不要。

## 廃止後 設定

- `/etc/nixos/system/software/dsh.nix` 之 `passkeyProxy.port = 8899;` 与
  `{ package = pkgs.dsh-webauthn-host; id = "passkey"; ... }` 删除。
- `pkgs.dsh-webauthn-host` 既 不存在。
- 注：2026-12-30 変更 **系統再構築 未実行**（当時 制約）。次回 rebuild 反映。
