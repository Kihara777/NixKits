# nixos-garbage-cleanup (Skill)

[中文](../../zh/skills/nixos-garbage-cleanup.md) | [English](../../en/skills/nixos-garbage-cleanup.md) | 日本語  | [偽中国語](../../pcn/skills/nixos-garbage-cleanup.md)

> NixOS のディスク掃除を対話的に行うスキル。既定キーワード「垃圾清理」は「読取専用の棚卸し → 対話的多選 → 確認 → 実行 → 詳細レポート」の順で進み、`dey-run` キーワードは何も削除しない読取専用の予演を行う。

## 基本情報

| 項目 | 値 |
|------|-----|
| タイプ | Coding Agent Skill |
| パス | `skills/nixos-garbage-cleanup/SKILL.md` |
| 注入 | `packages/dsh-nixos-shell.nix` の `nixosModeSkills`（ビルド時に `presets/nixos-mode/skills-nixos/` へ同梱。NixOSモード・メンテナンスモード・狐莉モードで共有） |
| 既定入口キーワード | `垃圾清理`、`清理垃圾`、`磁盘清理`、`清理磁盘`、`清理空间`、`磁盘满了` |
| dey-run 入口キーワード | 既定キーワードの前に「模擬」「只読」「測試」を付ける（例：`模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`）、または `dey-run`（別名 `dry-run`） |

## 機能

- **先に読取専用の棚卸し**：`df`/`du`、journal 使用量、Nix store の closure と世代、ゴミ箱、キャッシュ、ダウンロード、生成物
- **重要な操作の前に必ず対話的質問**：`ask_user_question` の多選で掃除範囲を選び（パス・推定解放量・リスク）、次に実パスとコマンドを列挙して再確認。未選択項目は触らない
- **dey-run 予演モード**：棚卸し・選択肢・推定解放量のみ。削除・vacuum・GC・変更は一切行わない（`nix-collect-garbage --dry-run` も厳密な読取専用ではなく、予演では禁止）
- **安全境界**：想定ルート内のパス検証、シンボリックリンクを追わない、ソース/素材/未選択を削除しない。Nix の落とし穴（`nix store optimise` は重複排除のみ、`nixos generation delete --all -y` はロールバック点を失い root が必要で GC まで容量は空かない）を明記
- **詳細レポート**：前後の `df`/inode、項目ごとの前後容量・結果・検証、保持項目、リスク・失敗、コマンドと終了コード、後続手順

## 使用

| 場景 | トリガー |
|------|------|
| 対話的掃除 | 「垃圾清理」「磁盘满了」「清理空间」など |
| 読取専用予演 | `模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`、または `dey-run`（`dry-run`） |
| Nix 容量調査 | store closure、世代、不要パスと GC 見積もり |
| 掃除後監査 | 範囲・解放量・保持項目のレポートが必要なとき |
