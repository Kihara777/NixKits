# dsh-nixos-shell

[中文](../zh/dsh-nixos-shell.md) | [English](../en/dsh-nixos-shell.md) | [日本語](../ja/dsh-nixos-shell.md)  | 偽中国語

NixOS 場景能力 DeepSeek Harness（DSH）插件 — shell 実行・工具引導・sudo 守護路由・読取専用 NixOS 診断**単一插件統合**。機能要件 `nixos-modern-cli` 技能場景由来（宣言式不変 NixOS、極小 PATH、現代 CLI、系統維護、Nix store 路徑罠）。

## 基本情報

| 項目 | 値 |
|------|-----|
| 種別 | DSH Host 插件（npm 包） |
| npm 名 | `@kihara777/dsh-nixos-shell` |
| 版 | `0.1.0` |
| 許可 | MIT |
| 要件 | 宿主 dsh 樹（`subprocess`/`timer`/`tools` 能力接点與 peer 依存） |
| 後継 | `dsh-nix-shell`（shell 工具 + sudo 守護）與 `dsh-skill-nixkits`（7 技能插件、廃止） |

## 工具

### nixos_shell — shell 実行器

| 參數 | 説明 |
|------|------|
| `command` | 実行 shell 命令（必填） |
| `tools` | 任意 POSIX 工具名列表、命令 `nix shell nixpkgs#<pkg>… --command` 経由実行。白名單：python3、python、grep、ls、cat、head、tail、wc、tr、sort、mkdir、rm、cp、mv、find、env、sed、bash、awk、git、curl、jq、ripgrep、rsync、htop、tree、unzip。通常 手入力 不要：命令 `command not found` 時 建構期 shell index 自動 bootstrap、結果 `bootstrap` 何 入 報告 |
| `allowHeavy` | 大型閉包（>300 MB）或 本地 store 無 包 的 bootstrap 許可（自動 bootstrap 許可 求 時 只） |
| `workdir` / `timeoutMs` / `env` | 作業目録 / 超時（設定上限）/ 追加環境変数（注入 NixOS PATH 合併） |
| `run_in_background` | `true` 時 dsh-jobs 後台任務登録 job id 即返（`job_output` 読取・`job_kill` 停止、無 client 側超時 — `sudo: true` 任務守護側請求毎上限）。`nixos-rebuild` 等長命令向 — 実行時間超工具結果喪失防。本地任務増分輸出対応；`sudo: true` 任務守護協議 v3 実行、`job_kill` 明示帯内取消行令守護殺子進程。**注意**：rebuild 活性化段 dsh service 再起（插件路徑焼込 service 単元）、進程内 job 記録清空 — rebuild 後 `nixos_cli op=generations` 検証完成。命令自體守護内継続完走（断絶絶不取消） |
| `sudo` / `justification` | sudo 守護套接字検出時有効：`sudo: true` 外部 root 実行器路由、`justification` 必填結果回顕 |

挙動：PATH 解決 `bash` 優先、失敗時 Nix store shell 路徑回退（内建工具 `spawn bash ENOENT` 修正）；全子進程完全 NixOS PATH 注入；輸出截断 + 溢出書類。

### nixos_cli — 読取専用 NixOS 診断

| op | 説明 |
|----|------|
| `capabilities` | nixos / nix-command / 解決 shell / sudo 守護検出、推奨 rebuild 命令與伝統→現代命令対照返 |
| `system-status` | `systemctl is-system-running` + 失敗単元一覧 |
| `generations` | 系統 profile 世代一覧（新→旧）。`limit` 既定 20・上限 200、現在世代與総数返 |
| `journal` | 指定 unit 日誌末尾（`unit` 必填、`*`/`%` 通配対応、末尾 `@` 自動 `*` 補全模板全實例対象。`lines` 既定 50 上限 500） |
| `audit-store-paths` | `~/.gitconfig`/`~/.bashrc`/`~/.zshrc`/`~/.profile` 内 `/nix/store/` 絶対路徑（gc 後無効化）走査、git 憑証助手形式検査修正規則提示 |
| `apply-status` | `nixos_apply` 状態 file 読取：build 記録 `$DSH_HOME/nixos-apply/*.status`、switch 瞬時単元 `/run/nixos-apply/<unit>.status`（`running …` / `done … exit=N`） |

### nixos_apply — 二段階系統設定適用

| 參數 | 説明 |
|------|------|
| `stage` | `build`（既定・同期）：`nixos build` 只 検証、稼働系統 触 不、失敗 停止；`switch`：瞬時 systemd 単元内 detach 活性化（dsh 再起）、`unit` / 状態 file 路 即返 |
| `flakeDir` | 設定目録、既定 `/etc/nixos`；build 与 switch 同一 `flakeDir` 必要（switch 同目録 最新 build exit 0 時 只 許可） |
| `justification` | `stage=switch` 必填：該活性化 必要 理由 一文 |
| `timeoutMs` | `stage=build` 只：構建超時（插件設定上限） |

`build` 同期返 `ok`/`exitCode`/`stderrTail`；`switch` 返 `{ detached: true, unit, statusFile, caller, note }`——**引渡 結末 非**：`nixos_cli op=apply-status` `done … exit=0` 読、`op=generations` 確認。

**再起動後 続行**（2026-12-23、対向 session 対応 追加）：引渡成功時、工具 呼出 session（通常 session 只）対 `resumeKind: "caller"` 標記 書込 以外、`ctx.get("agents").list()` 中 他 通常 session 且 `status === "running"` 列挙、各自 `resumeKind: "peer"` 標記（`callerSessionId`・`unit`・`statusFile`・`flakeDir`・`seq` 付）`$DSH_HOME/nixos-shell/apply-resume/<session>.json` 書込。結果 `peerResumeMarkers` / `peerResumeErrors` 追加。活性化 dsh 再起動後、次回 Host 起動 各標記 session 最後回合 検査：中断（open / interrupted / disposed）且 該回合 標記 以前 場合、`resolveAgent` + `followup` 経由 source `nixos-apply-resume` 中文継続 message 注入、`sessions.flush` 実行。回合正常完了 又 標記後 新回合 開始 場合 標記 破棄。呼出 session message 先 `op=apply-status` / `op=generations` 読 要求。対向 session message **別 session** 之 `nixos_apply --stage switch` 呼出 起因 再起動 説明（呼出 session id・unit・状態 file・flake 目録 付）、子 process / 背景 task / subagent 中断 済 注意、副作用 有 操作 再試行 前 反映 済 確 確認、task 本次活性化 依存 場合 只 `apply-status` / `generations` 読 要求。subagent session 与 失敗引渡 標記 書込 不；插件設定 `applyResume`（既定 `true`）本機能 無効化、`applyResumeDelayMs`（既定 `1500`）起動後 scan 遅延 制御。又、引渡成功後 dsh 実際再起動 前、`applyResumePeerSyncMs`（既定 `500`）毎 再列挙 標記 補書（seq 進行時 更新）、`applyResumePeerSyncWindowMs`（既定 10 分）継続——引渡後 実行開始 session 也 対象。期限満了 又 插件 unload 時 停止。

変更性維護（`nix store gc`、`nix store optimise` 経 `nixos_shell(sudo=true, justification=...)`；系統設定適用 経 `nixos_apply`）— 昇格常明示 justification 付。

## 架構

```
nixos-shell 插件
├─ nixos_shell ── 本地: ctx.subprocess（PATH 注入 + 溢出/超時）
│                └─ sudo: Unix 套接字 → nixkits-sudo@.service（root、systemd 套接字活性化）
└─ nixos_cli ──── 読取専用本地実行（systemctl / profile 軟連結 / journalctl / 設定書類走査）
```

sudo 守護 = systemd 套接字活性化 root 実行器（`nixkits-sudo-exec.js`、插件同梱）：接続毎 1 請求 JSON 協議（v3：client 請求 1 行写入連接開保持、守護首行即実行完了応答返終了；請求後一切輸入行 = 明示取消 — 子進程**進程組全体** SIGTERM、寛限後 SIGKILL。僅殺 shell 包装則管道写端継承孤児孫進程殘留守護応答不能故 — `job_kill` 帯内取消機構）。**断絶非取消**：rebuild 活性化段 dsh service 再起連接切断、断絶＝取消処理則 switch 活性化中途被殺部分活性化殘留、故対向消失時子進程分離態継続完走（守護側上限 6 時間、rebuild 命令自動用）。訪問制御套接字書類（dsh service 利用者所有、`0600`）。PATH 合併順：継承 env 先、明示 NixOS profile PATH 後（模版単元 systemd 既定 PATH 僅基礎 store 路徑）。

### rebuild / dsh 再起自動分離

`nixos_shell` 認識 `nixos-rebuild` / `nixos apply` / `systemctl restart dsh` 命令（`sudo: true`）自動包装 `systemd-run --collect` 瞬時単元（独立 cgroup）実行、呼出即返単元名（結果含 `detachedUnit`）。理由：経守護実行則命令引起 dsh 再起或 socket 停止連同呼出鏈自身殺（@ 實例與子進程同 cgroup、或 harness 進程即本呼出宿主）、活性化中途死 socket 不能自復、呼出結果亦失。分離実行則進程完走。進捗 `nixos_cli op=journal unit=nixkits-rebuild-<id>` 看、結果 `nixos_cli op=generations` 検証。

（`nixos_apply` switch 返 field `detachedUnit` 非 `unit`。）分離呼出結果**不聲稱構築成敗**：返 `detached: true` + `detachedUnit` + `note` 且 `exitCode` `null`（systemd-run 僅交接——交接成功非構築成功）。実結果一律 journal/generations 検証。

模組側「安定掛載点」（dsh.md 参照）配合：插件包更新不変 dsh/sudo 単元内容、普通 rebuild 不再起何物。插件更新明示 `systemctl restart dsh`（同自動分離）反映、sudo 実行器接続毎生成新連接自動新脚本。

sudo 套接字**呼出時**検証非 apply 時：rebuild 活性化中 socket 暫時消失、該窓起動 session 不永久失 `sudo` 參數——socket 復後即可用。

## 内嵌工具技能（tool-skills）

插件包为**各自有工具**提供内嵌「工具適応層」技能（包内 `packages/dsh-nixos-shell/tool-skills/`、`lib/tool-skills.js` / `@kihara777/dsh-nixos-shell/tool-skills` 在 apply 時登録；搭載于 nixos-mode、可被 fuli-mode / 掌灯模式継承）。汎用技能本体（`skills/` 樹）**照常配布**，適応層只講工具駆動、境界与反例，並指明該読哪个汎用技能：

| 工具 | 内嵌適応技能 | 対応汎用中核技能 |
|------|--------------|------------------|
| `nixos_shell` | `nixos-shell` | `nixos-modern-cli`、`nixos-garbage-cleanup`、`nixos-specialisation-tuning`、`recover-nixos-config` |
| `nixos_cli` | `nixos-cli` | `nixos-modern-cli`、`nixos-garbage-cleanup`、`nixos-specialisation-tuning` |
| `nixos_apply` | `nixos-apply` | `nixos-modern-cli`、`nixos-specialisation-tuning`、`recover-nixos-config` |

缺任一工具 `SKILL.md`、frontmatter `name` 不合、或出現未登録技能目録時，apply 直接抛錯（不静黙降級）。

## 使用

`nixkits.dsh` 模組宣言式安裝推奨（node_modules 注入 + 組合行生成）：

```nix
{
  nixkits.dsh = {
    sudo.enable = true;                 # sudo 守護配備與 NIXKITS_SUDO_SOCKET 注入
    plugins.packages = [{
      package = pkgs.dsh-nixos-shell;
      id = "nixos-shell";
      name = "@kihara777/dsh-nixos-shell";
    }];
  };
}
```

工具呼出：

```
nixos_shell(command = "nix flake check", tools = ["git" "jq"])

# 変更性維護：sudo 守護経由 root 実行
nixos_shell(command = "nixos-rebuild switch --flake /etc/nixos", sudo = true, justification = "...")

nixos_cli(op = "capabilities")
nixos_cli(op = "journal", unit = "dsh", lines = 30)
nixos_cli(op = "audit-store-paths")
```

## 配布之模式

本包 2 之 **Agent 預設（模式）** 同梱。両者挙動・組合構造・persona 行 schema・派生維護規則・導入断片、各自独立文書有：

| 模式 | id | 説明 | 文書 |
|------|-----|------|------|
| NixOS模式 | `nixos` | 宿主検証 + `nixos_shell` / `nixos_cli` + 開発 prompt | [modes/nixos.md](modes/nixos.md) |
| 狐莉模式 | `fuli` | NixOS模式派生；文書 / 日誌 / 更新点検技能 + 維護工作流、及 `rea-mcp` 経由 REA MCP 服務橋渡（本 session 限定） | [modes/fuli.md](modes/fuli.md) |

両者共 模組 `nixkits.dsh.presets.nixosMode` / `presets.fuliMode` 経由 **patch 行** 方式 profile 之 `cordis.patch.yml` 発行（dsh 0.2.0 以降 `$DSH_HOME/.agent-presets/<id>` 何 書 無）：

```nix
{
  nixkits.dsh = {
    plugins.packages = [{
      package = pkgs.dsh-nixos-shell;
      id = "nixos-shell";
      name = "@kihara777/dsh-nixos-shell";
    }];
    presets.nixosMode = true;
    presets.fuliMode = true;
  };
}
```

門控入口 包内子路 `@kihara777/dsh-nixos-shell/nixos-gate`、預設組合内限定掛載、全局 session 無影響。第三模式「新聞三要素模式」**本包配布無**、独立包 `dsh-preset-news-three-elements` 提供 —— [modes/news-three-elements.md](modes/news-three-elements.md) 参照。

