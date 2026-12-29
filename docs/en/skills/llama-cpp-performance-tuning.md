# llama-cpp-performance-tuning (Skill)

[中文](../../zh/skills/llama-cpp-performance-tuning.md) | English | [日本語](../../ja/skills/llama-cpp-performance-tuning.md)  | [偽中国語](../../pcn/skills/llama-cpp-performance-tuning.md)

> Measure and tune the generation speed of local llama.cpp inference on unified-memory devices, and decide whether parameter tuning has reached its limit.

## Info

| Item | Value |
|------|-------|
| Type | Coding Agent Skill |
| Path | `skills/llama-cpp-performance-tuning/SKILL.md` |

## Features

- **Three bottlenecks separated**: prefill, generation (decode), and concurrent throughput each have their own knobs
- **Measurement discipline**: stop the service and unload the model between runs, one variable at a time, 2–3 repeats, read `.timings`
- **Parameter map**: measured batch/ubatch, threads, flash-attn, KV types, poll, swa, and draft options
- **Speculation sweep**: MTP depth sweet spot, draft KV quantization, acceptance-rate reading
- **Bandwidth accounting**: theoretical vs measured bandwidth, effective weight-flow estimate, identifying "at the limit"
- **Concurrent throughput**: aggregate scaling and costs of `llama-batched-bench` and `--parallel`

## Usage

| Scenario | Trigger |
|----------|---------|
| Tuning | Push local llama.cpp generation speed to its ceiling |
| Speculation | Decide how deep MTP should go and where the sweet spot is |
| Bandwidth | Judge whether the memory-bandwidth wall has been reached |
| Concurrency | Evaluate aggregate throughput under concurrent requests |
