# dsh-webauthn-host（廃止）

[中文](../../zh/deprecated/dsh-webauthn-host.md) | [English](../../en/deprecated/dsh-webauthn-host.md) | 日本語 | [偽中国語](../../pcn/deprecated/dsh-webauthn-host.md)

[← 廃止プロジェクト索引](../../../DEPRECATED.md)

**状態**：廃止（2026-12-30）
**元の場所**：`packages/dsh-webauthn-host.nix` + `overlays/default.nix` + `flake.nix`
**現在**：パッケージと参照を削除。`/etc/nixos` の passkey プラグインと passkeyProxy も削除

## 何を解決したか

WebAuthn デバイスバインディング：Host 側に `/api/passkey` と `/api/passkey-bind` の
2 ルート、Web 側のサイドバー下に入口。資格情報は
`/home/kix/.dsh/passkey-credentials.json`。

## なぜ廃止できるか

**ajar の新スイートが VPS で検証済み**（2026-12-30：3 回連続 `ready=complete`、
`title=DeepSeek Harness`）。リモートアクセスは ajar が担う（ホスト確認 + クライアント
キー + チャネルバインディング）。WebAuthn を別系統として持つ必要がなくなった。

## 廃止後の設定

- `/etc/nixos/system/software/dsh.nix` から `passkeyProxy.port = 8899;` と
  `{ package = pkgs.dsh-webauthn-host; id = "passkey"; ... }` ブロックを削除。
- `pkgs.dsh-webauthn-host` はもう存在しない。
- 注：2026-12-30 の変更は**システム再構築を行っていない**（当時の制約）。次回の
  rebuild で反映される。
