# dsh-gemini-api

[中文](../zh/dsh-gemini-api.md) | [English](../en/dsh-gemini-api.md) | 日本語 | [偽中国語](../pcn/dsh-gemini-api.md)

Gemini マルチモーダル委譲プラグイン（DeepSeek Harness）——ユーザーの同意後、マルチモーダルタスクを Google Gemini / AI Studio へ渡す。

> **本プロジェクトは独立リポジトリへ移転しました**：<https://github.com/Kihara777/dsh-gemini-api>
>
> **完全なドキュメント（四言語）は新リポジトリ内にあります**：<https://github.com/Kihara777/dsh-gemini-api>
>
> 本ページは NixKits 固有の一節——**宣言的インストール**——のみを保持します。

## 基本情報

| 項目 | 値 |
|------|-----|
| ソースリポジトリ | <https://github.com/Kihara777/dsh-gemini-api> |
| npm 名 | `@kihara777/dsh-gemini-api` |
| 種別 | DSH プリセットプラグイン（ツール + 内蔵スキル） |
| バージョン | `0.1.0` |
| ライセンス | MIT |
| NixKits 側の役割 | 薄いラッパーパッケージ（宣言的インストール用）、ソースは持たない |

## インストール

### 方法 A：`dsh plugin add`（DSH ネイティブ）

```bash
dsh plugin --profile web add github:Kihara777/dsh-gemini-api
```

### 方法 B：宣言的（NixOS モジュール、本ページ固有）

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-gemini-api;
    id = "gemini-api";
    name = "@kihara777/dsh-gemini-api";
    # 任意の設定：enabled / defaultModel / allowedModels / models / outputDir …
  }];
}
```

> ⚠️ 方法 A と併用しないこと——同じ entry id を二重登録します。

## 薄いラッパーの更新方法

`packages/dsh-gemini-api.nix` は新リポジトリの `rev` と `hash`（ソースツリー）を一つずつ固定します。
アップグレード時は両方を更新してください。一般的な手順は `nix-flake-update-check` スキルを参照。

## 機能概要

- `gemini_analyze`：Gemini API 直接呼び出しでテキスト / 画像 / 音声 / 動画 / PDF を理解
- `gemini_generate`：画像 / 動画 / 音楽を生成
- `gemini_delegate`：ユーザー同意後に Gemini 4 サブエージェントを起動（3D は Blender スクリプト）
- 内蔵 `gemini-multimodal` スキル：トリガー、同意、結果評価
