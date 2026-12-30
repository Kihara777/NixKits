# ds-harness-remote（既廃止）

[中文](../../zh/deprecated/ds-harness-remote.md) | [English](../../en/deprecated/ds-harness-remote.md) | [日本語](../../ja/deprecated/ds-harness-remote.md) | 偽中国語

[← 廃止工程索引](../../../DEPRECATED.md)

**状態**：既廃止（2026-12-30）
**旧位置**：`packages/ds-harness-remote.nix` + `overlays/default.nix` + `flake.nix`
**現状**：包 削除済。`/etc/nixos` 2026-11-28 以降 参照 無

## 曾 何 解決

dsh-go（Android）之 Host 側：本機 dsh Relay Server 登録、客戸端
`Noise_IK_25519_ChaChaPoly_SHA256` 暗号通道 張。0.6.8。

## 何故 廃止 可能

`/etc/nixos` 2026-11-28 既 插件一覧 由 外（独自 `dsh-webauthn-server` 切替、
dsh-go 一時 接続不可）。今 ajar 検証済、遠隔接続 自前方式（VPS 之 lodge + hatch + clicker）保有。

## 廃止後 設定

- 設定 不要。`pkgs.ds-harness-remote` 既 不存在。
- dsh-go 一時 接続不可 —— 2026-11-28 明記 代償。
