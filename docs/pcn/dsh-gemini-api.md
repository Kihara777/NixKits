# dsh-gemini-api

[中文](../zh/dsh-gemini-api.md) | [English](../en/dsh-gemini-api.md) | [日本語](../ja/dsh-gemini-api.md) | 偽中国語

Gemini multi-modal 委譲 plugin（DeepSeek Harness）——利用者 同意後、text / image / audio / video / PDF 理解 與 image / video / music 生成 Google Gemini / AI Studio 委譲。

> **本 project 独立 repo 移転 済**：<https://github.com/Kihara777/dsh-gemini-api>
>
> **完全 document 新 repo 内 有**：<https://github.com/Kihara777/dsh-gemini-api>
>
> 本 page NixKits 固有 一節——**宣言的 install**——限定 保持。

## 基本情報

| 項目 | 値 |
|------|-----|
| source repo | <https://github.com/Kihara777/dsh-gemini-api> |
| package 名 | `@kihara777/dsh-gemini-api`（npm 未公開；配布 GitHub source + NixKits） |
| 種別 | DSH preset plugin（tool + 内蔵 skill） |
| 版 | `1.1.0` |
| license | MITNC-1.0 |
| NixKits 役割 | 薄 wrapper package（宣言的 install 提供）。source 保持 不 |

## 導入

### 方式 A：`dsh plugin add`（DSH native）

```bash
dsh plugin --profile web add github:Kihara777/dsh-gemini-api
```

### 方式 B：宣言的（NixOS module——本 page 固有）

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-gemini-api;
    id = "gemini-api";
    name = "@kihara777/dsh-gemini-api";
    # config（任意）：enabled / defaultModel / allowedModels / models / outputDir / retry / budget / usageLog …
  }];
}
```

> ⚠️ **方式 A 與 併用 不**——両者 同一 entry id 登録 故 重複。

## 薄 wrapper 更新

`packages/dsh-gemini-api.nix` 新 repo 的 一 `rev` 與 一 `hash`（source tree）固定。更新時 両方 同期 必要、一般手順 `nix-flake-update-check` 技能 有。

## 機能概要

- `gemini_analyze`：Gemini API 直接理解——text / image / audio / video / PDF；大容量 file Files API 経由
- `gemini_generate`：image / video / music 生成；image 與 video 比率/解像度/長 指定 可
- `gemini_delegate`：利用者 同意後 Gemini 4 subagent 起動（3D Blender script）；二次確認 省略 可 該子 限
- 認可：root 呼出 `askTimed`（120 秒 pending 送信 無）、錯誤分類 與 有界 retry、JSONL 使用賬本 與 設定可能 予算 guard
- 内蔵 `gemini-multimodal` skill：trigger、同意、失敗、結果評価
- DSH native 設定 page：索引 / `dsh plugin add` 之 profile 級 install 後、Web 之 **插件 → Gemini API** 頁 中 API 密鑰・model・endpoint 設定（volatile 即時反映；預設級掛載 非表示）
