---
name: llama-cpp-performance-tuning
description: 在统一内存（UMA）设备上把 llama.cpp 本地推理的性能调到头：区分 prefill、生成（decode）与并发吞吐三种瓶颈，按「每轮停服务卸载、单变量、2–3 次复测」的纪律扫 batch/ubatch、线程、KV 类型、flash-attn、poll、MTP 投机解码与并发批处理；用理论/实测内存带宽给生成速度封顶定位，并识别「参数侧到头」的边界。适用于调 llama.cpp 推理速度、扫 MTP 深度、评估并发吞吐、判断带宽瓶颈。
---

# llama.cpp 性能调优

用实测把 llama.cpp 的本地推理速度推到它的物理上限，并说清「还要不要继续调」。

硬件分面、电源档位与热管理见 `nixos-specialisation-tuning`；本技能只讲**性能测量与参数**。

## 先分清三种瓶颈

| 指标 | 由什么支配 | 主要旋钮 |
|------|-----------|---------|
| prefill（提示处理，t/s） | 计算并行度、批大小 | `--batch-size` / `--ubatch-size`、线程数 |
| 生成 decode（t/s） | 每 token 权重读取、MoE 访存 | 投机解码（MTP/draft）、draft KV 量化 |
| 并发吞吐（聚合 t/s） | 批处理摊薄权重读 | `--parallel` + 并发请求 |

不要拿 prefill 的参数去期待 decode 提速；反过来也一样。

## 测量纪律

1. **每轮只改一个变量**；测完 kill 实例，等 GTT / 已用显存回到未加载水位
   （UMA 上看 `/sys/class/drm/card*/device/mem_info_gtt_used`）再起下一轮。
2. 同配置测 **2–3 次**取均值；单次差异 <10% 当噪声；出现 57/56/51/50/49 这种散点就不要下结论。
3. 两种量具搭配：
   - `llama-bench -p 0 -n 256 -r 3 ...`：无 chat 模板、无投机的纯 tg 基线；
   - 真实 `llama-server` + 固定 agentic 请求（带 tools、长思考、`temperature 0`、`max_tokens 1024`）：才测得到带 MTP/模板的线上速度。
   - 读响应里的 `.timings`：`prompt_per_second`、`predicted_per_second`、`draft_n`、`draft_n_accepted`（接受率 = accepted / draft_n）。
4. 带宽用自己编译的 STREAM 式 copy/read/write（多线程 + 大缓冲）；`sysbench memory --memory-oper=read` 曾报出超过理论值的假读数，不用。

## 参数地图（Qwen4-35B-A3B / Radeon 8060S / UD-Q4_K_XL 实测，2026-12-29）

数字仅作量级参考，换模型/机器先重测。

| 旋钮 | 影响 | 实测 |
|------|------|------|
| `--batch-size` / `--ubatch-size` | prefill | 512/512 895、**1024/1024 947**、2048/1024 918、2048/2048 885、4096/2048 875 t/s；GTT 38.4 / 40.3 / 42.0 GiB → 不能照抄「越大越快」 |
| `--threads` | CPU 部分 | 16 ↔ 32 无差 |
| `--flash-attn` | attention / 量化 V 前置 | **量化 V cache 必须 `on`**，否则 `quantized V cache requires flash_attn to be enabled` |
| `--cache-type-k/v` | KV 内存 + attention | 主 KV `q4_0` 最快最省；`q8_0` 无差（+6.4 GiB），`f16` 更慢（+16 GiB） |
| `--spec-type draft-mtp` + `--spec-draft-n-max` | decode | off 31 / 1:37 / 2:46 / **3:48** / 4:46 / 5:43 / 6:41 / 8:36 t/s；接受率 83/75/66/61/50% → 甜点 3 |
| `--spec-draft-type-k/v q4_0` | draft KV | **48 → 50.4 t/s**（51/50/51），接受率 66→70%，GTT +267 MiB |
| `--spec-draft-n-min` | draft 下限 | n-min 2 均值 52.6 但 5 次里 3 次回 51/49 —— 不采 |
| `--spec-draft-p-min` | 贪心阈值 | 0.3 → 49（无益） |
| `--swa-full` | KV | 48（无差） |
| `--spec-draft-n-ubatch 256` | draft 物理批 | 48（无差，GTT 44.5 GiB） |
| `--spec-type ngram-simple` | 无重复 prompt | 26（更慢；只有长重复上下文才可能有用） |
| `--poll 50/100` | GPU 等待 | 28.74 vs 28.43（无差） |
| `models-max`（router） | 多模型共驻 | 只服务一个模型 → 1；`--models-memory-margin` 是 OOM 前卸载 LRU 的余量 |
| `--parallel` | 并发 | 见「并发」；会按槽分 `ctx-size` |

## 投机（MTP / draft）的扫法

- 从 0（关）开始，等距扫 n=1…5，必要时到 8；每档重复 3 次再看均值。
- 同时看两列：`predicted_per_second` 和 `draft_n_accepted / draft_n`；接受率随 n 递减，甜点通常是接受率还挂着 60–70% 的那档。
- **draft KV 也量化**往往比继续加深 n 划算：+5% 速度、只多几百 MiB。
- 「防浪费」类旋钮（`--spec-draft-n-min`、`p-min`）容易造出单次假增益——不重复到稳定就不采。

## 带宽账（判断「有没有到头」）

- 理论带宽 = 内存速率 × 位宽 / 8：LPDDR5X-8000 × 256-bit = **256 GB/s**（规格页 / dmidecode；UMA 上 GPU 显存就是系统内存）。
- 实测可达（自写 STREAM，16 线程）：copy **142.4**、read 117.0、write 107.4 GB/s；1 线程 copy 54.1。
- 有效权重流粗估 = decode t/s × (active params × 平均 bits/param / 8)。例：3B active × 5.19 bit ≈ 1.95 GB/token → 无投机 28.7 t/s ≈ 56 GB/s（理论的 22%、实测 copy 的 39%）。**标明这是粗估**。
- 离理论上限远（本机如此）时：**不要再扫单流参数**，差距来自 MoE 稀疏小矩阵、n-gram 随机访存、kernel 效率；要更高吞吐走并发。
- 投机后每步产多 token：50 t/s 的「等效 98 GB/s」是每 token 都当全读；实际前向约 16 步/s ≈ 32 GB/s。不要把等效数当真实流量。

## 并发吞吐

```bash
llama-batched-bench -m model.gguf -c 65536 -b 1024 -ub 1024 -t 32 -ngl 99 -fa on \
  -ctk q4_0 -ctv q4_0 -npp 512 -ntg 256 -npl 1,2,4,8,16,32,64
```

- 聚合 TG（无投机）实测：1=30.7 / 2=50.4 / 4=86.2 / 8≈112–119 / 16=170.6 / 32=219.9 / 64=**312.8 t/s**，到 64 仍未饱和。
- 真实 server（`--parallel 4`、`ctx-size 16384` → 每槽 4096、MTP3 + draft-KV）：单请求 54 t/s；4 路并发每请求 29–32 t/s，聚合 **113.3 t/s（2.1×）**，每请求延迟 10.1→17.3 s。
- `--parallel N` 按槽分 `ctx-size`；要保每槽 1M，总 ctx 要乘 N（内存代价别拍脑袋，没测就说没测）。
- 并发是聚合吞吐方向，不是单请求加速；单用户单流保持 `--parallel 1`。

## 陷阱与硬事实

- **router + worker = 两个 llama-server 进程**（父 router，子 worker 监听内部端口）——不是加载了两份模型。
- `/v1/models` 里多出的 `[cache]` 条目是 llama-server 从 HF cache 布局（`models--.../snapshots/...`）扫出来的：要消掉就把 GGUF 移出 HF cache 布局（如 `~/models/<name>/`）并改预设 `model=`；`models-max = 1` 兜底防止同驻两份。
- 预设 `model = "本地 gguf 路径"`，不要 `hf-repo`：上游发新版会按最新 revision 重下/卡住；本地缺失是显式失败。
- 旧 GGUF 可能已不在盘上（预设还在 → 启动日志一排 `No such file`）；清理旧预设前先确认权重存在。
- **旧模型/旧机器的调优数字不能照搬**：同一套参数在 DeepSeek-V4 与 Qwen4 上结论相反（ubatch 越大 prefill 越快 vs 越慢）。
- 对比时请求要同一条（同 prompt、温度、长度），否则生成长度的波动会被当成参数效果。
- **热 / 邻居负载会让同一配置漂 15–20%**：小设备上 73–78 °C、风扇 100%、load 1.7 时 tg 从 14.84 掉到 12.27 t/s。调参前先读温度/负载（如 linghud 的 `llctl state.get`），同温区比较、多轮交叉；否则会把热衰减当成参数效果。
- **第二台设备实测（Radeon 780M / 8840U / 25 GiB，Qwen3.5-9B Q4_K_M）**：pp2048 在 512/512、1024/1024、2048/1024 三档都约 332 t/s（2048/2048 无增益）；threads 8 仅 prefill +3%、tg 相同；KV q4_0/q8_0/f16 与 fa on/off 全在噪声内（tg 11.6–11.9）。**默认官方预设已近最优，不改**。无 MTP 头的 dense 模型不适用投机章节。

## 最小流程

```bash
# 1) 卸载：停系统服务，确认 GTT 回落
systemctl stop llama-cpp
cat /sys/class/drm/card1/device/mem_info_gtt_used

# 2) 无投机 tg 基线
llama-bench -m model.gguf -p 0 -n 256 -r 3 -b 1024 -ub 1024 -t 32 -ngl 99 \
  -fa on -ctk q4_0 -ctv q4_0 -o md

# 3) 带 MTP 的真实 server + 固定 agentic 请求（读 .timings）
llama-server --model model.gguf --alias <name> --host 127.0.0.1 --port 2027 \
  --jinja --ctx-size 1048576 --cache-type-k q4_0 --cache-type-v q4_0 \
  --threads 32 --batch-size 1024 --ubatch-size 1024 --parallel 1 \
  --spec-type draft-mtp --spec-draft-n-max 3 \
  --spec-draft-type-k q4_0 --spec-draft-type-v q4_0
# kill → 等 GTT 回落 → 下一轮
```
