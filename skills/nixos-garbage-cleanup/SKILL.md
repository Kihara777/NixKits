---
name: nixos-garbage-cleanup
description: NixOS 磁盘/垃圾清理交互式技能。默认入口关键词「垃圾清理」「清理垃圾」「磁盘清理」「清理磁盘」「清理空间」「磁盘满了」：先只读盘点，再用 ask_user_question 让用户勾选清理范围并确认，逐项执行、验证后输出详尽执行报告。提供 dey-run 预演模式：在默认入口关键词前加「模拟」「只读」「测试」（如「模拟垃圾清理」「只读清理空间」「测试磁盘清理」），或使用 `dey-run`（别名 `dry-run`）触发；只盘点与列选项，不执行任何删除或 GC。适用于 NixOS 分区写满、回收站/缓存/日志/HuggingFace 模型缓存/旧下载/项目生成物/Nix store 世代与不可达路径清理。
---

# NixOS 垃圾清理（交互式 + dey-run 预演）

把「清理磁盘」变成一条**先盘点、再提问、后执行、必留报告**的流程。不靠拍脑袋删目录。

## 两个入口（关键词不同）

| 入口关键词 | 模式 | 行为 |
|---|---|---|
| `垃圾清理` / `清理垃圾` / `磁盘清理` / `清理磁盘` / `清理空间` / `磁盘满了` | **默认（交互式清理）** | 盘点 → 交互式选择范围 → 交互式确认计划 → 执行 → 验证 → 详尽报告 |
| 任一默认关键词前加「**模拟**」「**只读**」「**测试**」（如 `模拟垃圾清理`、`只读清理空间`、`测试磁盘清理`）；或 `dey-run`（别名 `dry-run`、`垃圾清理 dey-run`） | **dey-run（预演，只读）** | 盘点 → 交互式选择要看哪些项 → 输出预演报告；**不删除、不 vacuum、不 GC、不改任何东西** |

> 当默认入口关键词前带「模拟/只读/测试」时，即使句子里同时出现「清理」字样，也**一律按只读预演**（dey-run）处理；`dey-run` / `dry-run` 同理。预演报告里要说明「要真清理请用不带前缀的默认入口关键词再次触发」。

## 受控工具环境的兼容边界

若当前会话提供内嵌工具适配层（`nixos-shell` / `nixos-cli` / `nixos-apply`），按它们驱动工具，本技能仍提供清理本体流程：

- 只读盘点/世代：用 `nixos_cli(op="generations")`、`op="system-status"`（`nixos_cli` 没有 GC 或删除操作）。
- 需要 root 的清理（journal vacuum、`nix store gc`、`nix-collect-garbage`、`nixos generation delete`）用 `nixos_shell(command=..., sudo=true, justification=...)` 执行；不要把 `sudo` 直接写进命令字符串（非交互环境可能卡住，也不走 root 守护）。
- `nixos_apply` 只负责系统配置 build→switch，不用于垃圾清理。
- 普通 shell 环境才按本技能里的 `sudo ...` 写法执行。

## 不可协商的规则

1. **先盘点，后提问。** 先用只读命令测量真实占用与路径，没量到大小就不编选项。量不到的标「未量到」，不要猜。
2. **关键操作前必须交互式提问。** 所有删除、清空、vacuum、GC、改系统世代的操作，在动手前用 `ask_user_question` 工具向用户呈现多选项（多选用 `multi_select: true`），每一项写清：名称、路径、预计释放、风险/可恢复性。不预选危险项；**用户没勾的一律不动**。若工具不可用，用纯文本问题问并等答复，绝不能自作主张。
3. **执行前二次确认。** 用户选完后，把最终要执行的**确切路径/命令/预计释放**列出来，再问一次「确认执行？」；高风险项（删回滚世代、清空回收站、删媒体/模型、删 `/tmp` 或下载目录）逐项写明代价。
4. **dey-run 只读。** 不运行任何破坏性命令，包括但不限于 `rm`、`rm -rf`、`truncate`、`journalctl --vacuum-*`、`nix-collect-garbage`、`nixos generation delete`、`nvme format`、清空 Trash、改文件。输出候选、预计释放、建议命令与风险即可。
5. **安全删除边界。** 删除前把目标解析为绝对路径并核对落在预期根目录内（如 `/home/USER/.cache/huggingface/hub/models--*`、`/home/USER/.local/share/Trash/files/*`）；拒绝 `..`、通配符逃逸和 symlink 目标；不要对未校验变量执行 `rm -rf`；不跟随符号链接；不删源码、已跟踪材料、用户未选内容；大项先列出「保留清单」。
6. **如实收尾。** 清理/失败/跳过/未验到分开写；释放量用前后 `df` 实测，不拿估算冒充；命令退出码保留；有失败或权限不足必须报告，不静默通过。
7. **清理完成后必须生成详尽执行报告**（见下方模板）；dey-run 也要生成预演报告，并明确标注「未执行任何修改」。

## 第一步：只读盘点（先跑这些）

```bash
date -Is; df -hT /; df -i /
# 顶层 / home 占用（避免无脑全盘 du，按目录逐块量）
for d in /home /var /tmp /boot /etc; do du -sx -B1M "$d"; done
du -sx -B1M /home/$(id -un)/* /home/$(id -un)/.[!.]* 2>/dev/null | sort -n | tail -30
du -sx -B1M ~/.cache/* ~/.local/share/* 2>/dev/null | sort -n | tail -25
# 日志
journalctl --disk-usage
# Nix store / 世代（注意：du /nix/store 可能很慢，可用 timeout 或后台）
ls -d /nix/var/nix/profiles/system-*-link 2>/dev/null
nix path-info -Sh /run/current-system 2>/dev/null
# 有 nixos-cli 时：nixos generation list；有工具适配层时：nixos_cli op=generations
# ⚠️ 不要把 `nix-collect-garbage --delete-older-than ... --dry-run` 当纯只读：
# 它可能清理 stale gcroots/临时 roots，且非 root 只覆盖用户 profile，看不到系统世代。
# 只读预演（dey-run）禁止调用它。
# 项目生成物（先确认哪些是 gitignore/未跟踪，避免删源码与材料）
git check-ignore -v <path> 2>/dev/null || true
```

常见候选与注意：

| 类别 | 例子 | 清理方式 | 风险/备注 |
|---|---|---|---|
| journal | `/var/log/journal` | `sudo journalctl --vacuum-size=500M` | 安全；保留近期日志 |
| 回收站 | `~/.local/share/Trash/{files,info}` | 清空（可提醒不可恢复） | 删前列出大项 |
| 用户缓存 | HuggingFace 模型、pip/npm/pnpm、浏览器缓存 | 按目录/模型删 | 可重新下载；注意网络与耗时 |
| 下载/媒体 | 重复压缩包、旧视频 | 只删用户勾选项 | 先比对已解压目录，保留原素材 |
| 项目生成物 | gitignored 的 `out/`、`frames/`、构建输出 | 只删**确认可再生**的生成目录 | `samples/` 等已跟踪/材料目录保留 |
| Nix 旧世代/不可达路径 | 保守：`sudo nix-collect-garbage --delete-older-than 1d`，或 `sudo nixos generation delete --older-than 1d -y` + `sudo nix store gc` | 现代等价：`sudo nixos generation delete --all -y` + `sudo nix store gc`；`nix-collect-garbage -d` 删全部旧世代 | 非 root 的 `nix-collect-garbage` 只处理用户 profile；`-d` 与 `--all -y` 会丢回滚点，需明确确认 |
| `nix store optimise -v` | store 去重 | 只做 hardlink，**不删任何东西** | 收益通常仅约 1 GiB 量级且慢，不等于 GC |
| 临时目录 | `/tmp` 旧文件 | 仅删明确无进程使用的旧件 | 活动会话/锁文件别动 |

> 常见陷阱：`nixos generation delete --all -y` 只删系统世代链接、**本身不释放空间**，必须随后 `nix store gc`；它需要 root（无 sudo 会失败），且会删掉所有非当前系统世代的回滚点。`nix-collect-garbage --dry-run` 不是严格只读（会清 stale roots，且非 root 覆盖不到系统 profile）。`nix store optimise -v` 只是去重，不是垃圾回收。

## 第二步：交互式选择（ask_user_question）

用 `ask_user_question` 发一个多选问题，选项来自盘点结果；每项 label 带名称与预计占用，description 写明路径/是否可再生/风险。例：

```json
{
  "id": "cleanup-items",
  "header": "选择要清理的内容",
  "question": "要清理哪些？可多选；选中的我会先核对路径与大小再执行，未选的不动。",
  "multi_select": true,
  "options": [
    { "label": "journal 压到 500M（约 3.5G）", "description": "journalctl --vacuum-size=500M；安全" },
    { "label": "清空回收站（约 20G）", "description": "~/.local/share/Trash；不可恢复" },
    { "label": "项目生成物（约 19G）", "description": "仅 gitignored 的 out/frames 等；保留源码与材料" },
    { "label": "Nix 旧世代 + 不可达路径 GC", "description": "保守：--delete-older-than 1d；激进 -d 会失去回滚点，另行确认" }
  ]
}
```

- 用户勾选后，**再问一次确认**（列出实际路径、命令、预计释放；高风险项逐个点名）。`dey-run` 模式仍可用这张问题表让用户选择**要预演哪些项**，但随后只出报告、不执行。
- 不要用「全选/默认全部」替用户做决定；不要因为用户说「清理一下」就跳过范围选择。

## 第三步：执行与验证（默认模式）

- 按已确认清单逐项执行；每项记录清理前大小、执行命令、退出码、清理后大小。
- 需要 root 的用 `sudo`；权限失败如实记录，不绕过。
- 删除后验证：目标不存在；保留项仍在（例如未选的媒体、材料、已解压目录）；`df -hT /` 前后对比；未选项未被改动。
- 计算释放量：优先用 `df` 差值，分项释放用执行前后 `du` 记录；两者对不上时并列写出，解释原因（硬链接/并行写入等）。

## 第四步：详尽报告（必须包含）

```markdown
## 清理执行报告 — YYYY-MM-DD HH:MM JST

**模式**：默认交互式清理（或 dey-run 预演，未执行任何修改）
**主机**：<hostname>　**分区**：/（<fs>）
**磁盘前后**：已用 X G（N%）→ Y G（M%）；可用 A G → B G；共释放约 Z G
**inode**：N% → M%

### 已执行 / 清理项
| 项目 | 路径/命令 | 清理前 | 释放 | 结果 | 验证 |
|---|---:|---:|---:|---|---|
| ... | ... | ... | ... | ✅/❌ | 已消失/保留项仍在 |

### 未选 / 保留（明确没动）
- ...

### 风险、失败与未验到
- ...

### 执行的命令与退出码
- `cmd` → exit 0 ...

### 后续
- （如自动 GC 定时器、下一次建议）
```

报告必须写清：时间、模式、主机/分区、前后 `df` 与释放量、逐项表（清理前/释放/结果/验证）、未选与保留项、风险/失败/未验到、命令及退出码、后续建议。任何一项缺失都不算完整报告。

## 反例（算翻脸）

- 没问用户就执行删除 / vacuum / GC → 失败。
- 用户没选的目录被删了 → 失败。
- `dey-run` 触发了任何删除或 GC → 失败。
- 只给「清理完了」没有前后读数、分项与保留项 → 报告不合格。
- 把 `nix store optimise` 当空间回收、或删了世代却不 GC 就宣称释放 → 误报。
