# 使用量リング（dsh-api-balance）

[中文](../zh/dsh-api-balance.md) | [English](../en/dsh-api-balance.md) | 日本語  | [偽中国語](../pcn/dsh-api-balance.md)

DeepSeek Harness の API 使用量・残高プラグイン「使用量リング」——webui の使用量リングとポップアップに口座残高・使用量内訳・グラフ・サービス状態を表示し、ローカル Breeze 音声通知に対応します。

> **本プロジェクトは独立リポジトリへ移転しました**：<https://github.com/Kihara777/dsh-api-balance>
>
> 完全なドキュメント（四言語）は新リポジトリ内にあります：<https://github.com/Kihara777/dsh-api-balance#文档>
>
> 本ページは NixKits 独自の二節——**宣言的インストール**と**ラッパー更新**——のみ残しています。

## 基本情報

| 項目 | 値 |
|------|-----|
| ソースリポジトリ | <https://github.com/Kihara777/dsh-api-balance> |
| npm 名 | `@kihara777/dsh-api-balance` |
| 安定版 | `0.4.0-rc.1.2`（バージョンとリリースタグは現行 DSH に追従） |
| 種別 | DSH Host + Client プラグイン |
| ライセンス | MITNC-1.1 |
| 作者 | 狐莉和小爪 |
| NixKits 側の役割 | 薄いラッパー：安定版は npm tarball を固定、unstable は GitHub `main` からビルド |

作者：狐莉和小爪。本プラグインは狐莉が小爪のアクセシビリティ支援のもとで開発しました（アクセシビリティ支援による開発声明）。製品界面は WCAG 2.2 AA 自審を完了（A/AA 56 項目中 47 通過・9 該当なし）。[プラグイン README](https://github.com/Kihara777/dsh-api-balance#アクセシビリティ声明) と [監査報告](https://github.com/Kihara777/dsh-api-balance/blob/main/docs/accessibility-audit.md) を参照。

## インストール

### 方式 A：`dsh plugin add`（DSH ネイティブ）

```bash
dsh plugin --profile web add @kihara777/dsh-api-balance@0.4.0-rc.1.2   # npm（推奨）
dsh plugin --profile web add github:Kihara777/dsh-api-balance        # GitHub main（不安定版）
```

### 方式 B：宣言的（NixOS モジュール）

NixKits は二つのラッパーパッケージを提供します：

- `pkgs.dsh-api-balance`：**安定版**。公開 npm tarball（現在 `0.4.0-rc.1.2`）を固定し再現可能。
- `pkgs.dsh-api-balance-unstable`：**不安定版**。プラグインリポジトリ `main` の固定 commit からソースをビルド（npm 不使用）。ローカル・先行試用向け。

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-api-balance;          # 安定版（npm 固定）
    # package = pkgs.dsh-api-balance-unstable; # 不安定版（GitHub main ビルド）
    id = "api-balance";
    name = "@kihara777/dsh-api-balance";
    # config（任意）：
    #   apiKeyEnv = "DEEPSEEK_API_KEY";   # credential-ref
    #   baseURL = "https://api.deepseek.com";
    #   browserScan = true;               # ローカルブラウザ自動スキャン
    #   browserScanIntervalMs = 21600000; # スキャン節流（デフォルト 6 時間）
  }];
}
```

> ⚠️ **方式 A と併用しない**——同じ entry id を重複登録してしまう。

`services.dsh-voice` は環境変数の注入に加え、DSH 起動時に `~/.config/dsh-api-balance/config.json`（`source: "nixos"`、権限 0600）を宣言的に生成してプラグインの音声設定として使います。`services.dsh-voice.devMode = false` は `devMode: false` を書き込み、プラグインの隠し開発者モードを強制無効化します（既定 true）。どの OS でも同じスキーマを手書きできます。外部サービスモード（NixKits 生成設定を含む）では音声状態・朗読・クローン音色だけを表示し、モデル既定は `services.dsh-voice.breeze.model` または設定ファイルで決まります。

## ラッパーの更新

- `packages/dsh-api-balance.nix`：安定版ラッパー。npm tarball の `version`・URL・`hash`（現在 `0.4.0-rc.1.2`）を固定。更新時は三つを同時に変更。
- `packages/dsh-api-balance-unstable.nix`：不安定版ラッパー。プラグイン `main` の `rev`・ソース `hash`・`npmDepsHash` を固定。更新時は三つを同時に変更。
- 汎用手順は `nix-flake-update-check` スキル。ローカルでは不安定版を使用。

## 機能概要

完全な機能説明は[新リポジトリのドキュメント](https://github.com/Kihara777/dsh-api-balance)にあります。概要：

- **残高**：DeepSeek 公式 `GET /user/balance`（API キー認証）
- **使用量**：当日 / 当月 / 30 日の消費（金額 + token + モデル別内訳）と日別 / 月別チャート
- **状態**：DeepSeek のサービス状態とイベント（失敗時は自動でこのページへ）
- **プラットフォームトークン**：既定でローカルブラウザのログイン状態から自動スキャン、手動接続はフォールバック
- **音声**：ローカル Breeze-TTS。外部サービスは設定ファイル / 環境変数で指定（本リポジトリの `services.dsh-voice` は NixOS 上で同じ `config.json` を生成し Breeze を管理、非 NixOS は同じスキーマを手書き可能）。非 NixOS Linux x64 ではプラグインが Breeze ランタイムをダウンロード・管理できます。「モデル / 音色 / 朗読」の 3 サブタブ、公式量子化バリアントとクローン音色、ピーク/オフピークと中国法定祝日の課金通知
- **UI 強化**：多言語（zh / en / ja）、ピーク時の赤テーマ、中国法定祝日テーマ（7 種の祝日色）、内容に合わせたパネル幅、Enter 改行切替、右上「…」メニューのフルスクリーン切替、前/次の質問ボタンなど
