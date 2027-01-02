# 用量環（dsh-api-balance）

[中文](../zh/dsh-api-balance.md) | [English](../en/dsh-api-balance.md) | [日本語](../ja/dsh-api-balance.md)  | 偽中国語

DeepSeek Harness 的 API 用量余額插件「用量環」——webui 用量圓環與弾出面板 表示 口座余額、用量明細、図表 與 service 状態、本地 Breeze 音声通知 対応。

> **本 project 独立 repo 移転 済**：<https://github.com/Kihara777/dsh-api-balance>
>
> 完全 docs（四語）新 repo 内：<https://github.com/Kihara777/dsh-api-balance#文档>
>
> 本 page NixKits 独自 二節——**宣言的 install** 與 **wrapper 更新**——只 残置。

## 基本情報

| 項目 | 値 |
|------|-----|
| 源码 repo | <https://github.com/Kihara777/dsh-api-balance> |
| npm 名 | `@kihara777/dsh-api-balance` |
| 安定版 | `0.4.0-rc.1.2`（版 與 release tag 現行 DSH 追従） |
| 種別 | DSH Host + Client plugin |
| license | MITNC-1.1 |
| 作者 | 狐莉和小爪 |
| NixKits 側 役割 | 薄 wrapper：安定版 npm tarball 固定、unstable GitHub `main` 自 build |

作者：狐莉和小爪。本 plugin 狐莉 小爪 無障礙輔助 下 開発（無障礙開発声明）；製品界面 WCAG 2.2 AA 自審 完了（A/AA 56 項目 中 47 通過・9 該当 無）。[plugin README](https://github.com/Kihara777/dsh-api-balance#無障礙声明) 與 [監査報告](https://github.com/Kihara777/dsh-api-balance/blob/main/docs/accessibility-audit.md) 参照。

## 導入

### 方式 A：`dsh plugin add`（DSH native）

```bash
dsh plugin --profile web add @kihara777/dsh-api-balance@0.4.0-rc.1.2   # npm（推奨）
dsh plugin --profile web add github:Kihara777/dsh-api-balance        # GitHub main（不安定版）
```

### 方式 B：宣言的（NixOS module）

NixKits 二 wrapper package 提供：

- `pkgs.dsh-api-balance`：**安定版**。公開 npm tarball（現在 `0.4.0-rc.1.2`）固定、再現可能。
- `pkgs.dsh-api-balance-unstable`：**不安定版**。plugin repo `main` 固定 commit 自 源码 build（npm 不使用）。本地・先行試用 向。

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-api-balance;          # 安定版（npm 固定）
    # package = pkgs.dsh-api-balance-unstable; # 不安定版（GitHub main build）
    id = "api-balance";
    name = "@kihara777/dsh-api-balance";
    # config 任意：
    #   apiKeyEnv = "DEEPSEEK_API_KEY";   # credential-ref
    #   baseURL = "https://api.deepseek.com";
    #   browserScan = true;               # 本機瀏覽器自動掃描
    #   browserScanIntervalMs = 21600000; # 掃描節流（預設 6 時間）
  }];
}
```

> ⚠️ **方式 A 併用 不**——同一 entry id 重複登録。

`services.dsh-voice` 環境変数 注入 以外、DSH 起動時 `~/.config/dsh-api-balance/config.json`（`source: "nixos"`、権限 0600）宣言的 生成、plugin 音声 設定 使用。`services.dsh-voice.devMode = false` 生成 file `devMode: false` 書、plugin 隠 開発者 mode 強制無効（既定 true）。任意 OS 同 schema 手写 可。外部 service mode（NixKits 生成設定 含）plugin 音声状態・朗読・clone 音色 只 表示、model 既定 `services.dsh-voice.breeze.model` 或 設定 file 決定。

## wrapper 更新

- `packages/dsh-api-balance.nix`：安定版 wrapper。npm tarball 的 `version`・URL・`hash`（現在 `0.4.0-rc.1.2`）固定。更新時 三者 同時 変更。
- `packages/dsh-api-balance-unstable.nix`：不安定版 wrapper。plugin `main` 的 `rev`・源码 `hash`・`npmDepsHash` 固定。更新時 三者 同時 変更。
- 汎用手順 `nix-flake-update-check` 技能。本地 不安定版 使用。

## 機能概要

完全機能説明 新 repo [document](https://github.com/Kihara777/dsh-api-balance) 所在。概要：

- **余額**：DeepSeek 公式 `GET /user/balance`（API key 認証）
- **用量**：当日 / 当月 / 30 日 消費（金額 + token + model 別内訳）與 日別 / 月別 chart
- **状態**：DeepSeek service 状態 與 event（失敗時 自動 此 page 落）
- **platform token**：既定 本機瀏覽器 login 状態 自 自動 scan、手動接続 fallback
- **音声**：本地 Breeze-TTS。外部 service 設定 file / 環境変数 指定（本 repo `services.dsh-voice` NixOS 上 同 `config.json` 生成・Breeze 管理、非 NixOS 同 schema 手写 可）；非 NixOS Linux x64 plugin 設定内 Breeze runtime download・托管 可。「model / 音色 / 朗読」3 子標籤、公式量化 variant 與 clone 音色、峰/谷與中国法定祝日課金通知
- **UI 強化**：多言語（zh / en / ja）、峰時赤 theme、中国法定祝日 theme（7 套祝日色）、内容 合 panel 幅、Enter 改行 switch、右上「…」menu fullscreen switch、前/次 質問 button 等
