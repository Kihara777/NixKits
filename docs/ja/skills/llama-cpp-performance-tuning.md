# llama-cpp-performance-tuning (Skill)

[中文](../../zh/skills/llama-cpp-performance-tuning.md) | [English](../../en/skills/llama-cpp-performance-tuning.md) | 日本語  | [偽中国語](../../pcn/skills/llama-cpp-performance-tuning.md)

> 統一メモリ装置上で llama.cpp ローカル推論の生成速度を測定・調整し、パラメータ側が限界に達したかを判断する。

## 基本情報

| 項目 | 値 |
|------|-----|
| タイプ | Coding Agent Skill |
| パス | `skills/llama-cpp-performance-tuning/SKILL.md` |

## 機能

- **三つのボトルネックを分離**：prefill・生成（decode）・並発吞吐、それぞれの調整項目
- **測定の規律**：各回でサービス停止とモデル卸载、単一変数、2–3 回復測、`.timings` を読む
- **パラメータ地図**：batch/ubatch、threads、flash-attn、KV 種別、poll、swa、draft 項目の実測
- **投机走査**：MTP 深さの甘点、draft KV 量化、受容率の判定
- **帯域計算**：理論と実測の帯域、有効重み流の推定、「限界」の識別
- **並発吞吐**：`llama-batched-bench` と `--parallel` の聚合 scaling と代償

## 使用

| 場面 | トリガ |
|------|--------|
| 調優 | llama.cpp ローカル推論の生成速度を上限へ押し上げる |
| 投机 | MTP をどこまで深くするか、甘点はどこかを知る |
| 帯域 | メモリ帯域の壁に達したかを判断する |
| 並発 | 並発リクエスト下の聚合吞吐を評価する |
