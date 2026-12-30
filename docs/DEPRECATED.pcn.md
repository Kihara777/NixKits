# 廃止工程

[中文](../DEPRECATED.md) | [English](DEPRECATED.en.md) | [日本語](DEPRECATED.ja.md)  | 偽中国語

本文件 NixKits 中**曾 保守、現在 廃止** 工程 之 **索引**。各工程 詳細
（曾 何 解決、為何 廃止 可能、廃止後 設定方法）各自 独立 説明文書 参照。

廃止 無価値 意味 非 —— 多数 項目 上流 同等 能力 内蔵 理由。記録 故、
後 来者 同一 穴 踏 無、回帰時 過去 判断 速 辿 可能。

## 一覧

| 工程 | 上流状態（廃止理由） | 旧位置 |
|------|------|--------|
| [comfyui-rocm 補丁工程](pcn/deprecated/comfyui-rocm.md) | 上流 comfyui-nix 0.34.0 ROCm 支援 内蔵 | `modules/comfyui-rocm.nix` + 三補丁 |
| [mcp-searxng 自前 package](pcn/deprecated/mcp-searxng.md) | 上流 nixpkgs 収録済（2026-08-29、現在 2.6.0） | `packages/mcp-searxng.nix` + 三 build workflow |
| [nixkits-package-upstream skill 名](pcn/deprecated/nixkits-package-upstream.md) | `upstream-audit` 置換（2026-10-20 分割：読取専用監査 + 本機私有提出層） | `skills/nixkits-package-upstream/` |
| [obs-bilibili-stream 自前 package](pcn/deprecated/obs-bilibili-stream.md) | 上流 nixpkgs 収録（PR #574725、2026-10-19 merge、10-20 `nixos-unstable` 到達） | `packages/obs-bilibili-stream.nix` + 二 build workflow |
| [dsh-webauthn-host 插件](pcn/deprecated/dsh-webauthn-host.md) | ajar 新套件 VPS 上 検証済（2026-12-30）、遠隔接続 ハ 其方 担当 | `packages/dsh-webauthn-host.nix` + overlay/flake |
| [ds-harness-remote 插件](pcn/deprecated/ds-harness-remote.md) | 2026-11-28 ニ /etc/nixos カラ 削除、ajar モ 検証済 | `packages/ds-harness-remote.nix` + overlay/flake |
