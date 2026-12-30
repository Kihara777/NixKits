# ds-harness-remote（廃止）

[中文](../../zh/deprecated/ds-harness-remote.md) | [English](../../en/deprecated/ds-harness-remote.md) | 日本語 | [偽中国語](../../pcn/deprecated/ds-harness-remote.md)

[← 廃止プロジェクト索引](../../../DEPRECATED.md)

**状態**：廃止（2026-12-30）
**元の場所**：`packages/ds-harness-remote.nix` + `overlays/default.nix` + `flake.nix`
**現在**：パッケージを削除。`/etc/nixos` は 2026-11-28 以降参照していない

## 何を解決したか

dsh-go（Android）の Host 側：ローカルの dsh を Relay Server に登録し、クライアントが
`Noise_IK_25519_ChaChaPoly_SHA256` で暗号チャネルを張る（0.6.8）。

## なぜ廃止できるか

`/etc/nixos` は 2026-11-28 に既にプラグイン一覧から外していた（独自の
`dsh-webauthn-server` に切り替え、dsh-go は一時的につながらない状態）。今は ajar も
検証済みで、リモートアクセスは自前のスキーム（VPS 上の lodge + hatch + clicker）を
持っている。

## 廃止後の設定

- 設定不要。`pkgs.ds-harness-remote` はもう存在しない。
- dsh-go は一時的につながらない —— 2026-11-28 に明記した代償。
