# 新聞三要素模式（Agent 預設）

[中文](../../zh/modes/news-three-elements.md) | [English](../../en/modes/news-three-elements.md) | [日本語](../../ja/modes/news-three-elements.md)  | 偽中国語

> 極簡模式派生之**読取専用**創作預設：実在新聞形式 露風速報 創作。此処「新聞三要素」**必到三人主人公**——巴蘭尼科夫、尤丁采夫、布亜諾夫——session 初期化時 技能包全体 online 取得。

## 基本情報

| 項目 | 値 |
|------|-----|
| 模式 id | `news-three-elements` |
| 配布方式 | **独立包** `dsh-preset-news-three-elements`（`packages/dsh-preset-news-three-elements.nix`）。`@deepseek-ai/dsh-agent-preset` patch 行（`preset.patch.yml`）一本 為 profile 併合、preStart 包内 `share/dsh-agent-presets/news-three-elements` 至 `$DSH_HOME/.agent-presets/news-three-elements/` 整体組立。**同一目録 亦 NixKits 插件索引 従  install 可能 DSH bundle**（`cordis.patch.yml`、内蔵 plugin 包内 subpath export 名）——二経路 択一 |
| 有効化選項 | `nixkits.dsh.presets.newsThreeElements = true` |
| 包上書（任意） | `nixkits.dsh.presets.newsThreeElementsPackage`（既定 `pkgs.dsh-preset-news-three-elements`） |
| 派生元 | 極簡模式（dsh 同梱 `minimal` 預設） |
| 技能依存 | 倉庫 `skills/news-three-elements/`（session 起動時 online 取得、同梱 snapshot fallback） |

## 動作

**TASS、Meduza、iStories 綜合電** —— 本倉庫 engineering desk 通報 依、本模式所行唯一個：技能従之速報創作。其他挙動以下：

- **読取専用**：閲覧系工具限定掛載（`read`、`read_image`、`glob`、`grep`、`web_search`、`web_fetch`、`skill`、`ask_user_question`）；`write` / `edit` 雖 工具表掲載、呼出 一律 `readonly-gate` 通信社文体 拒否（許可一覧外 既定拒否故、将来追加工具 亦誤通過無）。読取 範囲 限定：絶対 path **工作区・添付目録・`/tmp`・自身技能包**（取得 cache + 同梱 snapshot）配下 唯許可、範囲外 拒否（相対 path 文件系統側 解決 委譲）。
- **三人到着**：本模式「新聞三要素」報道学三要素 非、実在三人 遊技製作者——巴蘭尼科夫（『War Thunder』製作者）、尤丁采夫（Gaijin 創業者）、布亜諾夫（Battlestate 創業者）——。速報本文 必 三人出現、一人欠 即 改稿。利用者 素材持込 共創 亦 同様：素材 導火線、三人 固定装備。
- **素材優先、接続不能時 唯拒否**：三人主人公・露風報道外殻・遊技機構 何 亦触 請求（業界噂、機構不満、時事追及、他人 小噺、一枚 screenshot）一律 素材 見做——先 検索 補、三人 掛 一篇 仕立。**「報道創作請求 非」理由 拒否 禁止。** 仮定疑問（「布亜諾夫 系統『淘汰済』判定 場合如何？」）**既発生事** 書、反問 論証 無。名指無人物（「某位制作人」「毎日経済模型 弄 奴」）身分対応表 三人中一 対応、姓名補完 要求 無。素材不足 事実外殻 唯補、拒否理由 非。
- **素材 導火線 唯一——検索無 発稿不可**（`news-material` plugin 厳格門）：利用者素材 手掛 唯一、本文 其回 検索 書直——**抽出 → 投射 → 張替** 三工程。利用者原文 連続 8 字以上 漢字 写 不可（数 対象 漢字 唯、故 拉丁文字 作品名 命中無。「本稿取材」一行 素材 意図的引用、故 除外）。門 二段：書出前、人 message 受理 step「取材鉄律」同送；納品時（`agent/turn-stopping`——loop 回合 閉前 読直 停止境界）其回合自身 log 読——**`web_search` / `web_fetch` 呼出 一度 無、或 利用者原文 写** 回合 「編輯部退稿」返、同回合 別 step 走。**退稿 回合毎 一度** 限、故 無視 model 無限 loop 無。素材範囲 利用者 message 與 其 model 指示 文件（其回合 `read` 結果）。検索結果 素材 含 無——通信社 言回 再利用 本模式 目的 其物。
- **online 技能包**：session 起動時 倉庫 `skills/news-three-elements/` 全包取得（5 書類、8 秒上限；失敗時 0/30/120 秒再試、長時間 session 6 時間毎再確認）。先 局所最新副本登録（cache 優先、無時同梱 snapshot）。五書類 **並列取得**、**ETag 条件付請求** 送信——内容不変時 304 返 唯、書直 無。技能包 読取専用掛載、速報 disk 殘留無。
- **開始時問答**：session 初期化完了後 三択提示（client 側 自由入力 可）。選択 `agent.followup()` 経由 本 session 最初 user message 化。利用者 回答前 自発発言 場合、問 **自動撤回**、其一文 開始合図 化。自由入力回答 一律拒否、「请点选上方选项」促。此規則 縛 対象 開始時問答 其物 唯、着席後 質問 上 素材優先規則 処理。
- **言語審査**：簡体中文以外之請求 一律拒否（漢字無 / 仮名 / 諺文 plugin 硬検出、且 **判定対象 人 発言 唯**——harness 注入 承認通知・技能目録 不算（英語 系統一行 簡体中文 依頼 範囲外 誤判定 防止）、繁体中文 **保守的繁体専用字判定** 一追加、高信頼時 唯命中、残余 model 委譲）。拒絶文 中国語通信社文体 書就、其後**《好意》 同一拒絶文之 localize 版 添付**——訳文 出現 **言語審査 引金 場合 限定**、且 **相手 実際使用言語 其物**（英語 英語、日語 日語、繁体中文 繁体中文。第三言語 置換 不可）。簡体中文 利用者 対 拒絶 **訳文 添付無**——言語自体 正当、翻訳対象 無。中国語学習示唆 **毎回引直**。引 対象 **人**——三名製作者自 一名 無作為選択、遊技 人 従（Yudintsev 與 Bulannikov → "War Thunder"、Buyanov → "Escape from Tarkov"）。此 「緑之梟」軟体 加 四通等確率、一回拒否 必 一物 唯。更 **連続同一物 引無**（直前引 項目 次抽選 除外）。「緑之梟」文脈合時「绿毛鸡」略称可。
- **拒否素材 其場取得**：上規則 尚 接続不能 請求 唯 拒否流程 入。拒否毎（言語審査回 含）先 Web 検索、当日実際報道表現・公式言訳・機関発表 素材化。理由・文型・結末反転 前回 再利用 不可。機械的反復 本模式最重大失態 視、語調 常「至極真面目 出鱈目」底色 通。

## 組合構造

| 行 | 出所 | 役割 |
|------|------|------|
| `persona`（`complete: true`） | dsh 内蔵 | 唯一 prompt 源：読取専用境界、三人定義、素材優先判定、開始時暗号表、素材共同創作、拒否話術 |
| `tool-fs` / `tool-fs-search` / `tool-web` / `tool-skill` / `tool-ask-user` | dsh 内蔵 | 読取専用 surface |
| `news-skill` / `news-opening` / `news-language` / `news-material` / `readonly-gate` | 本包 `plugins/*.js` | online 取得、開始時問答、言語門、取材門（検索無 発稿不可）、読取専用 guard |

宣言経路 包内 plugin profile 従 相対路（`../../.agent-presets/news-three-elements/plugins/*.js`）掛載——dsh 0.2.0 之 `baseUrl` 乃 profile 目録（預設目録 非）；plugin Node 組込 module 限定依存故、組立済目録 内 解決可能、node_modules 不要。bundle 経路（`cordis.patch.yml`） 此 5 行 包内 subpath export 名（`@kihara777/dsh-preset-news-three-elements/<id>`） 変更、plugin manager profile 之 node_modules 至 install 後 解決可能。

## 導入

二経路**択一**（同時有効化 同一預設 id `news-three-elements` 衝突）：

### 方式 A：DSH 插件索引（bundle）

DSH 実験性「自定義插件索引」有効化 → 插件 → 発見 → 索引源 <https://kihara777.github.io/NixKits/index.json> 追加 → `@kihara777/dsh-preset-news-three-elements` install。新規 session 之 Agent 預設一覧 中 現「新聞三要素模式」。

### 方式 B：NixOS 宣言

```nix
{
  nixkits.dsh.presets = {
    newsThreeElements = true;
    # 任意：自前 / 上書之預設包 差替
    # newsThreeElementsPackage = pkgs.dsh-preset-news-three-elements;
  };
}
```

`nix flake check` 通過、`nixos apply` 完了後、session 模式選択器 直「新聞三要素模式」現。

## 注意

- **二配布経路**：`preset.patch.yml`（NixOS 宣言） 與 `cordis.patch.yml`（bundle） 本文 内蔵 5 plugin 行 之 `name` 唯 差異。`develop/check-preset-derivation.py` 一致 検査、`package.json` 之 `engines.dsh` `^0.3.0-rc.4` 宣言。
- **整体再構築、seed-once 非**：preStart 包内内容目録 `$DSH_HOME/.agent-presets/news-three-elements/` 組立（rm -rf 後 copy、包 唯 出所）。更新/活性化 上書、手編集 亦 上書。
- **変更希望場合**：包内 `preset.patch.yml` 與 `share/dsh-agent-presets/news-three-elements/` 源 変更、或 別 id 利用者預設 保存；`$DSH_HOME/.agent-presets/news-three-elements/` 直接編集 次回活性化 上書 被。
- 包内 plugin `news-skill` 取得技能包 `$DSH_HOME/.cache/news-three-elements/` 書込——此唯一書込操作。
