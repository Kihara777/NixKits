# llama-cpp-performance-tuning (技能)

[中文](../../zh/skills/llama-cpp-performance-tuning.md) | [English](../../en/skills/llama-cpp-performance-tuning.md) | [日本語](../../ja/skills/llama-cpp-performance-tuning.md)  | 偽中国語

> 統一記憶装置上 以 llama.cpp 本地推論 生成速度 測定・調整、調整項目側 限界 到達 判断。

## 基本情報

| 項目 | 値 |
|------|-----|
| 種別 | Coding Agent Skill |
| 路 | `skills/llama-cpp-performance-tuning/SKILL.md` |

## 機能

- **三隘路 分離**：prefill・生成（decode）・並発呑吐 各々 調整項目
- **測定規律**：各回 服務停止 與 模型卸載、単一変数、2–3 回復測、`.timings` 読取
- **調整項目地図**：batch/ubatch、threads、flash-attn、KV 種別、poll、swa、draft 項目 実測
- **投机走査**：MTP 深 甘点、draft KV 量化、受容率 判定
- **帯域計算**：理論 與 実測 帯域、有効重流 推定、「限界」識別
- **並発呑吐**：`llama-batched-bench` 與 `--parallel` 之 聚合 scaling 與 代償

## 使用

| 場面 | 契機 |
|------|--------|
| 調優 | llama.cpp 本地推論 生成速度 上限 押上 |
| 投机 | MTP 何処迄 深、甘点 何処 知 |
| 帯域 | 記憶帯域 壁 到達 判断 |
| 並発 | 並発要求下 聚合呑吐 評価 |
