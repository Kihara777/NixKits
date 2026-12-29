# llama-cpp-performance-tuning (Skill)

中文 | [English](../../en/skills/llama-cpp-performance-tuning.md) | [日本語](../../ja/skills/llama-cpp-performance-tuning.md)  | [偽中国語](../../pcn/skills/llama-cpp-performance-tuning.md)

> 在统一内存设备上度量和调优 llama.cpp 本地推理的生成速度，判断参数侧是否已经到头。

## 基本信息

| 项目 | 值 |
|------|-----|
| 类型 | Coding Agent Skill |
| 路径 | `skills/llama-cpp-performance-tuning/SKILL.md` |

## 功能

- **三种瓶颈分开**：prefill、生成（decode）与并发吞吐各自的旋钮
- **测量纪律**：每轮停服务卸载模型、单变量、2–3 次复测、读 `.timings`
- **参数地图**：batch/ubatch、threads、flash-attn、KV 类型、poll、swa、draft 选项的实测
- **投机扫描**：MTP 深度甜点、draft KV 量化、接受率判读
- **带宽账**：理论 vs 实测带宽、有效权重流估算、识别「到头」
- **并发吞吐**：`llama-batched-bench` 与 `--parallel` 的聚合 scaling 与代价

## 使用

| 场景 | 触发 |
|------|------|
| 调优 | 要把本地 llama.cpp 推理的生成速度提到上限 |
| 投机 | 想知道 MTP 开多大、甜点在哪 |
| 带宽 | 要判断是否已经达到内存带宽瓶颈 |
| 并发 | 要评估并发请求下的聚合吞吐 |
