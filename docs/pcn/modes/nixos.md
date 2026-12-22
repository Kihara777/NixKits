# NixOS模式（Agent 預設）

[中文](../../zh/modes/nixos.md) | [English](../../en/modes/nixos.md) | [日本語](../../ja/modes/nixos.md)  | 偽中国語

> 創造模式基盤之 NixOS 専用代理：session 初期化時宿主検証（非 NixOS 全実行拒否）、`nixos_shell` / `nixos_cli` / `nixos_apply`、内嵌工具適応技能 與 NixOS 効率開発 prompt 読込。

## 基本情報

| 項目 | 値 |
|------|-----|
| 模式 id | `nixos` |
| 配布方式 | dsh-nixos-shell 包内 `presets/nixos-mode/preset.patch.yml`、`@deepseek-ai/dsh-agent-preset` patch 行一本、profile `cordis.patch.yml` 差込（dsh 0.2.0；0.1.x 曾 `$DSH_HOME/.agent-presets/nixos` seed-once copy） |
| 有効化選項 | `nixkits.dsh.presets.nixosMode = true` |
| 派生元 | 創造模式（dsh 同梱 `cordis` 預設） |
| 文書 | [dsh-nixos-shell.md](../dsh-nixos-shell.md)（本模式配布之包） |

## 動作

- **宿主検証**：`nixos-gate` apply 時 `/etc/NIXOS` 與 `/etc/os-release` 読取；非 NixOS 則全実行拒否工具 guard 登録、拒否 prompt 節（他模式切替要求）注入——NixOS 未導入機器 安全掛載可能。
- **工具**：`nixos_shell`（PATH 注入 / `nix shell` 工具引導 / sudo 守護路由）、`nixos_cli`（読取専用診断：capabilities / system-status / generations / journal / audit-store-paths / apply-status）、`nixos_apply`（二段階設定適用：`stage=build` 同期検証、`stage=switch` 瞬時単元内 detach 活性化）。
- **prompt**：NixOS 効率開発指南（宣言式系統之本質、包管理、路徑罠）。
- **技能**（10 個）：上流 `@deepseek-ai/dsh-agent-preset` 共 配布 之 `cordis-plugin-development`、`editing-cordis-compositions`（預設 上流 其 直接 mount、自前 副本 持 不）；倉庫 `skills/` 樹 自 建構期 subset `skills-nixos/` 経由 登録 之 5 個汎用技能 `nixos-modern-cli`、`recover-nixos-config`、`nixos-specialisation-tuning`、`nixos-garbage-cleanup`、`agent-self-maintenance`；及 3 個内嵌工具適応技能 `nixos-shell`、`nixos-cli`、`nixos-apply`（`nixos-tool-skills` 行 登録）。
- **組合**：創造模式完全工具面 + `persona` 行（`prefix` 限定 設定、`complete` **未設定**、故 実行時 context 依然 連結）+ `nixos-gate` + `nixos-shell` + `nixos-tool-skills` 三行。

## persona 行（預設身份）

組合 `@deepseek-ai/dsh-persona` 行掛載、該 session 身份 prompt 付與（配備既定 persona 遮蔽）：

| 字段 | 型 | 既定値 | 説明 |
|------|------|--------|------|
| `prefix` | string | —（**必須**） | 身份 prompt 前置。欠落時 plugin 読込失敗（`$.prefix missing required value`） |
| `suffix` | string | `""` | 実行時 context 之後 付加之後置 |
| `complete` | boolean | `false` | `true` 時 persona 完全 prompt、実行時 context 付加無 |
| `includeRuntimeContext` | boolean | `true` | 実行時 context（model、作業目録 等）付加可否 |

> **升級注意**：`prefix` dsh 0.1.5-alpha.2 以降**必須**（従前字段名 `text`）。預設依然 `text` 記述時、persona plugin 読込失敗 **session 生成経路全体巻込**——`session/create` 失敗後、設定画面・llm 提供方一覧・session 履歴 全読込不可、前端 `llm/listProviders failed: Failed to fetch` 與 `commands/list` 無限再試現。**該症状「model 設定画面 error」與根本原因同一、network 或 reverse proxy 問題 誤診不可**；dsh 升級後 預設内各 plugin 行 config schema 検証必須。

## 導入

```nix
{
  nixkits.dsh = {
    plugins.packages = [{
      package = pkgs.dsh-nixos-shell;
      id = "nixos-shell";
      name = "@kihara777/dsh-nixos-shell";
    }];
    presets.nixosMode = true;
  };
}
```

rebuild 後、session 之模式選択器「NixOS模式」選択即可。

## 注意

- **0.2.0 以降 目録 複製 不**：預設 profile patch 層 `@deepseek-ai/dsh-agent-preset` 行一本、本文 包内 `preset.patch.yml` 従 逐字 取（stable 通道 指定 rev、alpha HEAD 追随）。旧版 置 `$DSH_HOME/.agent-presets/nixos` 0.2.0 読 不 歴史残骸、模組 **意図的 削除 不**（旧契約 該副本 編集 尊重 約定済）。預設 変 場合 包内 `preset.patch.yml` 変 事。
- 門控入口 包内子路 `@kihara777/dsh-nixos-shell/nixos-gate`、預設組合内限定掛載、全局 session 無影響。
