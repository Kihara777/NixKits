# dsh-gemini-api

中文 | [English](../en/dsh-gemini-api.md) | [日本語](../ja/dsh-gemini-api.md) | [偽中国語](../pcn/dsh-gemini-api.md)

Gemini 多模态委派插件（DeepSeek Harness）——经用户同意后，把多模态任务交给 Google Gemini / AI Studio。

> **本项目已迁出为独立仓库**：<https://github.com/Kihara777/dsh-gemini-api>
>
> **完整文档在新仓库内**：<https://github.com/Kihara777/dsh-gemini-api>
>
> 本页只保留 NixKits 独有的一节——**声明式安装**。

## 基本信息

| 项目 | 值 |
|------|-----|
| 源码仓库 | <https://github.com/Kihara777/dsh-gemini-api> |
| 包名 | `@kihara777/dsh-gemini-api`（暂不发布 npm；渠道为 GitHub 源码 + NixKits） |
| 类型 | DSH 预设插件（工具 + 内置技能） |
| 版本 | `1.1.0` |
| 许可 | MITNC-1.0 |
| NixKits 侧角色 | 薄封装包（提供声明式安装），不承载源码 |

## 安装

### 方式 A：`dsh plugin add`（DSH 原生）

```bash
dsh plugin --profile web add github:Kihara777/dsh-gemini-api
```

### 方式 B：声明式（NixOS 模块，本页独有）

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-gemini-api;
    id = "gemini-api";
    name = "@kihara777/dsh-gemini-api";
    # config 可选：enabled / defaultModel / allowedModels / models / outputDir / retry / budget / usageLog …
  }];
}
```

> ⚠️ 不要与方式 A 同时使用——两者注册同一 entry id 会重复。

## 薄封装的更新方式

`packages/dsh-gemini-api.nix` 固定新仓库的一个 `rev` 与一个 `hash`（源码树）。
升级时同步更新两者，通用流程见 `nix-flake-update-check` 技能。

## 功能概览

- `gemini_analyze`：直连 Gemini API 理解文本 / 图片 / 音频 / 视频 / PDF；大文件走 Files API
- `gemini_generate`：生成图像 / 视频 / 音乐；图像与视频可带比例/分辨率/时长等参数
- `gemini_delegate`：用户同意后启动 Gemini 4 子代理（3D 走 Blender 脚本）；仅该子代理可免二次确认
- 授权：主代理调用经 `askTimed` 提问（120 秒 pending 不外发）；错误分类与有界重试；JSONL 用量账本与可配置预算守卫
- 内置 `gemini-multimodal` 技能：触发、确认、失败与结果评估
- DSH 原生设置页：经索引 / `dsh plugin add` 作为 profile 级插件行安装后，在 Web 的 **插件 → Gemini API** 页配置 API 密钥、模型与端点（volatile 热更新；掌灯预设挂载不显示）
