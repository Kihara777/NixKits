# 廃止プロジェクト

[中文](../DEPRECATED.md) | [English](DEPRECATED.en.md) | 日本語  | [偽中国語](DEPRECATED.pcn.md)

本ファイルは NixKits において**かつて保守され、現在は廃止された**プロジェクトの
**索引**である。各プロジェクトの詳細（かつて何を解決していたか、なぜ廃止できるか、
廃止後の設定方法）は、それぞれ独立した説明文書を参照のこと。

廃止は無価値という意味ではない —— ほとんどの項目は**上流が同等の能力を内蔵した**
ことが理由である。記録しておくことで、後から来る者が同じ穴を踏まずに済み、
回帰時に過去の判断を素早く辿れる。

## 一覧

| プロジェクト | 上流の状態（廃止理由） | 旧位置 |
|------|------|--------|
| [comfyui-rocm パッチプロジェクト](ja/deprecated/comfyui-rocm.md) | 上流 comfyui-nix 0.34.0 が ROCm サポートを内蔵 | `modules/comfyui-rocm.nix` + 三つのパッチ |
| [mcp-searxng 自前パッケージ](ja/deprecated/mcp-searxng.md) | 上流 nixpkgs が収録済み（2026-08-29、現在 2.6.0） | `packages/mcp-searxng.nix` + 三つのビルドワークフロー |
| [nixkits-package-upstream スキル名](ja/deprecated/nixkits-package-upstream.md) | `upstream-audit` に置換（2026-10-20 分割：読取専用監査 + 本機私有提出層） | `skills/nixkits-package-upstream/` |
| [obs-bilibili-stream 自前パッケージ](ja/deprecated/obs-bilibili-stream.md) | 上流 nixpkgs が収録（PR #574725、2026-10-19 マージ、10-20 に `nixos-unstable` へ） | `packages/obs-bilibili-stream.nix` + 二つのビルドワークフロー |
| [dsh-webauthn-host プラグイン](ja/deprecated/dsh-webauthn-host.md) | ajar 新スイートが VPS で検証済（2026-12-30）、リモートアクセスはそちらへ | `packages/dsh-webauthn-host.nix` + overlay/flake |
| [ds-harness-remote プラグイン](ja/deprecated/ds-harness-remote.md) | 2026-11-28 に /etc/nixos から削除、ajar も検証済 | `packages/ds-harness-remote.nix` + overlay/flake |
