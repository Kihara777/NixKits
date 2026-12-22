# nixos-garbage-cleanup (技能)

[中文](../../zh/skills/nixos-garbage-cleanup.md) | [English](../../en/skills/nixos-garbage-cleanup.md) | [日本語](../../ja/skills/nixos-garbage-cleanup.md)  | 偽中国語

> NixOS 磁盘垃圾清理 交互式技能。既定关键词「垃圾清理」経「読取専用棚卸 → 交互多選 → 確認 → 実行 → 詳細報告」；`dey-run` 关键词只読取予演、不削除任何物。

## 基本情報

| 項目 | 値 |
|------|-----|
| 種別 | Coding Agent Skill |
| 路 | `skills/nixos-garbage-cleanup/SKILL.md` |
| 注入 | `packages/dsh-nixos-shell.nix` 的 `nixosModeSkills`（構建期同梱入 `presets/nixos-mode/skills-nixos/`；NixOS模式・維護模式・狐莉模式共用） |
| 既定入口关键词 | `垃圾清理`、`清理垃圾`、`磁盘清理`、`清理磁盘`、`清理空间`、`磁盘满了` |
| dey-run 入口关键词 | 既定关键词前加「模擬」「只読」「測試」（例：`模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`）；或 `dey-run`（別名 `dry-run`） |

## 機能

- **先読取専用棚卸**：`df`/`du`、journal 用量、Nix store closure 与世代、回収箱、cache、download、生成物
- **重要操作前必交互式質問**：`ask_user_question` 多選清掃範囲（路・推定解放量・risk），次列実路/命令再確認；未選一律不動
- **dey-run 予演模式**：只棚卸・選択肢・推定解放量，不実行削除、vacuum、GC 或任何変更（`nix-collect-garbage --dry-run` 亦 厳密 只読取 非、予演 禁止）
- **安全境界**：予期根目録内的路検証、不追 symlink、不削除 source/材料/未選；明記 Nix 罠（`nix store optimise` 只重複排除；`nixos generation delete --all -y` 失 rollback 点、要 root、不 GC 不解放空間）
- **詳細報告**：前後 `df`/inode、逐項清理前/解放/結果/検証、保留与未選、risk 与失敗、命令与 exit code、後続建議

## 使用

| 場景 | 触発 |
|------|------|
| 交互式清掃 | `垃圾清理`、`磁盘满了`、`清理空间` 等 |
| 只読取予演 | `模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`、或 `dey-run`（`dry-run`） |
| Nix 空間調査 | store closure、世代、不可達路与 GC 見積 |
| 清掃後審計 | 要範囲・解放量・保留項的報告 |
