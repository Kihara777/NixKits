# dsh-gemini-api

[中文](../zh/dsh-gemini-api.md) | [English](../en/dsh-gemini-api.md) | [日本語](../ja/dsh-gemini-api.md) | 偽中国語

Gemini multi-modal 委譲 plugin（DeepSeek Harness）——利用者 同意後、text / image / audio / video / PDF 理解 與 image / video / music 生成 Google Gemini / AI Studio 委譲。

> **本 project 独立 repo 移転 済**：<https://github.com/Kihara777/dsh-gemini-api>
>
> **完全 document（四言語）新 repo 内 有**：<https://github.com/Kihara777/dsh-gemini-api>
>
> 本 page NixKits 固有 一節——**宣言的 install**——限定 保持。

## 基本情報

| 項目 | 値 |
|------|-----|
| source repo | <https://github.com/Kihara777/dsh-gemini-api> |
| npm 名 | `@kihara777/dsh-gemini-api` |
| 種別 | DSH preset plugin（tool + 内蔵 skill） |
| 版 | `0.1.0` |
| license | MIT |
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
    # config（任意）：enabled / defaultModel / allowedModels / models / outputDir …
  }];
}
```

> ⚠️ **方式 A 與 併用 不**——両者 同一 entry id 登録 故 重複。

## 薄 wrapper 更新

`packages/dsh-gemini-api.nix` 新 repo 的 一 `rev` 與 一 `hash`（source tree）固定。更新時 両方 同期 必要、一般手順 `nix-flake-update-check` 技能 有。

## 機能概要

- `gemini_analyze`：Gemini API 直接理解——text / image / audio / video / PDF
- `gemini_generate`：image / video / music 生成
- `gemini_delegate`：利用者 同意後 Gemini 4 subagent 起動（3D Blender script）
- 内蔵 `gemini-multimodal` skill：trigger、同意、結果評価
