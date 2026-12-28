# 新闻三要素模式（Agent 预设）

DeepSeek Harness 的只读创作模式 Agent 预设（id `news-three-elements`）：以真实新闻格式编造俄式快讯，三位主角（巴兰尼科夫、尤丁采夫、布亚诺夫）必须到齐；会话启动即在线获取技能包，开场三选一，非简体中文请求一律拒绝。

## 安装

两种路线**择一**，同时启用会出现同 id 预设重复：

| 路线 | 安装 |
|------|------|
| DSH 插件索引（bundle） | 设置 → 插件 → 发现 → 添加索引源 `https://kihara777.github.io/NixKits/index.json`（需开启实验性自定义插件索引），安装 `@kihara777/dsh-preset-news-three-elements`；新会话的 Agent 预设列表出现「新闻三要素模式」 |
| NixOS 声明式 | `nixkits.dsh.presets.newsThreeElements = true;` |

## 组成

| 文件 | 作用 |
|------|------|
| `cordis.patch.yml` | bundle 路线：插入 `preset-news-three-elements` 行（`@deepseek-ai/dsh-agent-preset`），自带插件用本包导出名 `@kihara777/dsh-preset-news-three-elements/<id>` |
| `preset.patch.yml` | NixOS 声明式路线：同一预设，自带插件按 `../../.agent-presets/news-three-elements/plugins/*.js` 相对 profile 解析 |
| `plugins/*.js` | 5 个自带插件：`news-skill`（在线技能包）、`news-opening`（开场问答）、`news-language`（语言门）、`news-material`（取材门）、`readonly-gate`（只读守卫） |
| `bundled/news-three-elements/` | 技能包内置快照（与仓库 `skills/news-three-elements/` 逐字节一致） |
| `locale/*.json`、`icon.svg` | 插件管理器的标题 / 描述 / 图标 |

## 注意

- 需要 DSH `^0.4.0-rc.1 || ^0.3.0-rc.4`（`engines.dsh`）。
- `preset.patch.yml` 与 `cordis.patch.yml` 的元数据与插件结构由 `develop/check-preset-derivation.py` 核对一致。
