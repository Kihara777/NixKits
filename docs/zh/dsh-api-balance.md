# 用量环（dsh-api-balance）

中文 | [English](../en/dsh-api-balance.md) | [日本語](../ja/dsh-api-balance.md)  | [偽中国語](../pcn/dsh-api-balance.md)

DeepSeek Harness 的 API 用量余额插件「用量环」——在 webui 用量圆环与弹出面板中显示账户余额、用量明细、图表与服务状态，并支持本地 Breeze 语音提醒。

> **本项目已迁出为独立仓库**：<https://github.com/Kihara777/dsh-api-balance>
>
> 完整文档（四语）在新仓库内：<https://github.com/Kihara777/dsh-api-balance#文档>
>
> 本页只保留 NixKits 独有的两节——**声明式安装**与**封装更新方式**。

## 基本信息

| 项目 | 值 |
|------|-----|
| 源码仓库 | <https://github.com/Kihara777/dsh-api-balance> |
| npm 名 | `@kihara777/dsh-api-balance` |
| 稳定版 | `0.4.0-rc.1.2`（版本与 release tag 跟随当前 DSH 版本） |
| 类型 | DSH Host + Client 插件 |
| 许可 | MITNC-1.1 |
| 作者 | 狐莉和小爪 |
| NixKits 侧角色 | 薄封装：稳定包锁 npm tarball；unstable 包从 GitHub `main` 构建 |

作者：狐莉和小爪。本插件由狐莉在小爪的无障碍辅助下开发（无障碍开发声明）；产品界面已完成 WCAG 2.2 AA 自审（56 条 A/AA 准则 47 通过、9 不适用），详见 [插件仓库 README](https://github.com/Kihara777/dsh-api-balance#无障碍声明) 与 [审计报告](https://github.com/Kihara777/dsh-api-balance/blob/main/docs/accessibility-audit.md)。

## 安装

### 方式 A：`dsh plugin add`（DSH 原生）

```bash
dsh plugin --profile web add @kihara777/dsh-api-balance@0.4.0-rc.1.2   # npm（推荐）
dsh plugin --profile web add github:Kihara777/dsh-api-balance        # GitHub main（不稳定）
```

### 方式 B：声明式（NixOS 模块）

NixKits 提供两个封装包：

- `pkgs.dsh-api-balance`：**稳定版**，从 npm 发布的 tarball 锁定（当前 `0.4.0-rc.1.2`），可复现。
- `pkgs.dsh-api-balance-unstable`：**不稳定版**，从插件仓库 `main` 的固定 commit 拉源码构建，不走 npm；本地/尝鲜使用。

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-api-balance;          # 稳定版（npm 锁定）
    # package = pkgs.dsh-api-balance-unstable; # 不稳定版（GitHub main 构建）
    id = "api-balance";
    name = "@kihara777/dsh-api-balance";
    # config 可选：
    #   apiKeyEnv = "DEEPSEEK_API_KEY";   # credential-ref
    #   baseURL = "https://api.deepseek.com";
    #   browserScan = true;               # 本机浏览器自动扫描
    #   browserScanIntervalMs = 21600000; # 扫描节流（默认 6 小时）
  }];
}
```

> ⚠️ **不要与方式 A 同时使用**——两者注册同一 entry id 会重复。

`services.dsh-voice` 除注入环境变量外，还会在 DSH 启动时声明式生成 `~/.config/dsh-api-balance/config.json`（`source: "nixos"`，权限 0600）作为插件的语音配置；`services.dsh-voice.devMode = false` 会写入 `devMode: false` 强制禁用插件隐藏开发者模式（默认 true）；任何系统都可手写同一 schema。外部服务模式（含 NixKits 生成的配置）下插件只显示语音状态、朗读与克隆音色，模型默认由 `services.dsh-voice.breeze.model` 或配置文件决定。

## 封装更新方式

- `packages/dsh-api-balance.nix`：稳定包，锁定 npm tarball 的 `version`、URL 与 `hash`（当前 `0.4.0-rc.1.2`）；升级时同步改三者。
- `packages/dsh-api-balance-unstable.nix`：不稳定包，固定插件 `main` 的一个 `rev` 与 `hash`、`npmDepsHash`；升级时同步改三者。
- 通用流程见 `nix-flake-update-check` 技能；默认本地使用不稳定包。

## 功能概览

完整功能说明见[新仓库文档](https://github.com/Kihara777/dsh-api-balance)。概要：

- **余额**：DeepSeek 官方 `GET /user/balance`（API key 认证）
- **用量**：当日 / 当月 / 30 日消耗（金额 + token + 分模型明细）与按日 / 按月图表
- **状态**：DeepSeek 服务状态与事件（接口失败自动落到该页）
- **平台令牌**：默认从本机浏览器登录态自动扫描，手动连接为回退
- **语音**：本地 Breeze-TTS；外部服务由配置文件 / 环境变量指定（本仓 `services.dsh-voice` 在 NixOS 上生成同一份 `config.json` 并管理 Breeze，非 NixOS 可按同一 schema 手写）；非 NixOS Linux x64 也可在插件设置里下载并托管 Breeze 运行时；设置分「模型 / 音色 / 朗读」三个子标签，支持官方量化模型与克隆音色，峰谷计费与法定节假日低谷提示
- **界面增强**：多语言（zh / en / ja）、峰时红色标识、法定节假日主题（7 套节日色）、面板按内容自适应宽度、回车换行开关、右上「…」菜单切换全屏、上一条 / 下一条提问圆钮等
