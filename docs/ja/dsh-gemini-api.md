# dsh-gemini-api

[中文](../zh/dsh-gemini-api.md) | [English](../en/dsh-gemini-api.md) | 日本語 | [偽中国語](../pcn/dsh-gemini-api.md)

Gemini マルチモーダル委譲プラグイン（DeepSeek Harness）——ユーザーの同意後、マルチモーダルタスクを Google Gemini / AI Studio へ渡す。

> **本プロジェクトは独立リポジトリへ移転しました**：<https://github.com/Kihara777/dsh-gemini-api>
>
> **完全なドキュメントは新リポジトリ内にあります**：<https://github.com/Kihara777/dsh-gemini-api>
>
> 本ページは NixKits 固有の一節——**宣言的インストール**——のみを保持します。

## 基本情報

| 項目 | 値 |
|------|-----|
| ソースリポジトリ | <https://github.com/Kihara777/dsh-gemini-api> |
| パッケージ名 | `@kihara777/dsh-gemini-api`（npm 未公開。配布は GitHub ソース + NixKits） |
| 種別 | DSH プリセットプラグイン（ツール + 内蔵スキル） |
| バージョン | `1.1.0` |
| ライセンス | MITNC-1.1 |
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
    # 任意の設定：enabled / defaultModel / allowedModels / models / outputDir / retry / budget / usageLog …
  }];
}
```

> ⚠️ 方法 A と併用しないこと——同じ entry id を二重登録します。

## 薄いラッパーの更新方法

`packages/dsh-gemini-api.nix` は新リポジトリの `rev` と `hash`（ソースツリー）を一つずつ固定します。
アップグレード時は両方を更新してください。一般的な手順は `nix-flake-update-check` スキルを参照。

## 機能概要

- `gemini_analyze`：Gemini API 直接呼び出しでテキスト / 画像 / 音声 / 動画 / PDF を理解。大容量ファイルは Files API
- `gemini_generate`：画像 / 動画 / 音楽を生成。画像と動画は比率・解像度・長さなどを指定可能
- `gemini_delegate`：ユーザー同意後に Gemini 4 サブエージェントを起動（3D は Blender スクリプト）。二次確認を省略できるのはこの子だけ
- 認可：ルート呼び出しは `askTimed`（120 秒 pending は送信なし）、エラー分類と有界リトライ、JSONL 使用台帳と設定可能な予算ガード
- 内蔵 `gemini-multimodal` スキル：トリガー、同意、失敗、結果評価
- DSH ネイティブ設定ページ：索引 / `dsh plugin add` の profile 級インストール後、Web の **プラグイン → Gemini API** で API キー・モデル・エンドポイントを設定（volatile で即時反映、プリセット級マウントでは非表示）
