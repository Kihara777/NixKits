# dsh-nixos-shell

[中文](../zh/dsh-nixos-shell.md) | [English](../en/dsh-nixos-shell.md) | 日本語  | [偽中国語](../pcn/dsh-nixos-shell.md)

NixOS シナリオ能力のための DeepSeek Harness（DSH）プラグイン — shell 実行・ツールブートストラップ・sudo デーモンルーティング・読み取り専用 NixOS 診断を**単一プラグインに統合**。機能要件は `nixos-modern-cli` スキルのシナリオに由来する（宣言的で不変な NixOS、最小限の PATH、モダン CLI、システムメンテナンス、Nix store パスの落とし穴）。

## 基本情報

| 項目 | 値 |
|------|-----|
| 種別 | DSH Host プラグイン（npm パッケージ） |
| npm 名 | `@kihara777/dsh-nixos-shell` |
| バージョン | `0.1.0` |
| ライセンス | MIT |
| 要件 | ホスト dsh ツリー（`subprocess`/`timer`/`tools` 能力接続点と peer 依存） |
| 後継 | `dsh-nix-shell`（shell ツール + sudo デーモン）と `dsh-skill-nixkits`（7 スキルプラグイン、廃止） |

## ツール

### nixos_shell — shell 実行器

| パラメータ | 説明 |
|-----------|------|
| `command` | 実行する shell コマンド（必須） |
| `tools` | 任意の POSIX ツール名リスト。コマンドは `nix shell nixpkgs#<pkg>… --command` 経由で実行。ホワイトリスト：python3、python、grep、ls、cat、head、tail、wc、tr、sort、mkdir、rm、cp、mv、find、env、sed、bash、awk、git、curl、jq、ripgrep、rsync、htop、tree、unzip。通常は手入力不要：コマンドが `command not found` を返すとビルド期 shell インデックスから自動 bootstrap し、結果の `bootstrap` で何を入れたか報告する |
| `allowHeavy` | クロージャが大きい（>300 MB）またはローカル store に無いパッケージの bootstrap を許可（自動 bootstrap が許可を求めたときのみ） |
| `workdir` / `timeoutMs` / `env` | 作業ディレクトリ / タイムアウト（設定上限あり）/ 追加環境変数（注入 NixOS PATH にマージ） |
| `run_in_background` | `true` で dsh-jobs バックグラウンドジョブを登録し job id を即時返す（`job_output` で読取・`job_kill` で停止、クライアント側タイムアウトなし — `sudo: true` ジョブはデーモン側のリクエスト毎上限あり）。`nixos-rebuild` 等の長いコマンド向け — 実行時間超過によるツール結果喪失を防ぐ。ローカルジョブは増分出力対応；`sudo: true` ジョブはデーモン協議 v3 で実行し、`job_kill` は明示的帯内取消行でデーモンに子プロセスを殺させる。**注意**：rebuild の活性化段階で dsh サービスが再起動し（插件パスはサービスユニットに焼き込み）、プロセス内ジョブ記録は消える — rebuild 後は `nixos_cli op=generations` で完了を検証すること。コマンド自体はデーモン内で完了まで走り続ける（断絶は決して取消ではない） |
| `sudo` / `justification` | sudo デーモンソケット検出時に有効：`sudo: true` で外部 root 実行器へルーティング。`justification` は必須で結果にエコーされる |

挙動：PATH 解決可能な `bash` を優先し、失敗時は Nix store の shell パスへフォールバック（内蔵ツールの `spawn bash ENOENT` を修正）；全子プロセスに完全な NixOS PATH を注入；出力は切り詰め + スピルファイル。

### nixos_cli — 読み取り専用 NixOS 診断

| op | 説明 |
|----|------|
| `capabilities` | nixos-cli / nix-command / 解決 shell / sudo デーモンを検出し、推奨 rebuild コマンドと伝統→モダンコマンド対照を返す |
| `system-status` | `systemctl is-system-running` + 失敗ユニット一覧 |
| `generations` | システムプロファイル世代一覧（新→旧）。`limit` 既定 20・上限 200、現在世代と総数を返す |
| `journal` | 指定ユニットのログ末尾（`unit` 必須、`*`/`%` ワイルドカード対応、末尾 `@` は自動で `*` を補いテンプレート全インスタンスを対象。`lines` 既定 50・上限 500） |
| `audit-store-paths` | `~/.gitconfig`/`~/.bashrc`/`~/.zshrc`/`~/.profile` 内の `/nix/store/` 絶対パス（gc 後に無効化）を走査し、git 認証ヘルパーの形式を検査して修正規則を提示 |
| `apply-status` | `nixos_apply` の状態ファイルを読む：build 記録は `$DSH_HOME/nixos-apply/*.status`、switch 一時ユニットは `/run/nixos-apply/<unit>.status`（`running …` / `done … exit=N`） |

### nixos_apply — 2 段階システム設定適用

| パラメータ | 説明 |
|-----------|------|
| `stage` | `build`（既定・同期）：`nixos build` のみ検証し、稼働中システムに触れず失敗で停止；`switch`：一時 systemd ユニット内 detach 活性化（dsh を再起動）し `unit` / 状態ファイルパスを即返 |
| `flakeDir` | 設定ディレクトリ、既定 `/etc/nixos`；build と switch は同じ `flakeDir` を使う必要（switch は同ディレクトリの最新 build が exit 0 のときのみ許可） |
| `justification` | `stage=switch` 必須：なぜその活性化が必要かの一文 |
| `timeoutMs` | `stage=build` のみ：ビルドタイムアウト（プラグイン設定上限あり） |

`build` は `ok`/`exitCode`/`stderrTail` を同期返却；`switch` は `{ detached: true, unit, statusFile, caller, note }` を返す——**引渡しは結末ではない**：`nixos_cli op=apply-status` が `done … exit=0` になるまで読み、`op=generations` で確認する。

**再起動後の再開**（2026-12-23、対向セッション対応を追加）：引渡し成功時、ツールは呼び出しセッション（通常セッションのみ）に `resumeKind: "caller"` マーカーを書くほか、`ctx.get("agents").list()` のうち `status === "running"` の他の通常セッションを列挙し、それぞれに `resumeKind: "peer"` マーカー（`callerSessionId`・`unit`・`statusFile`・`flakeDir`・`seq` 付き）を `$DSH_HOME/nixos-shell/apply-resume/<session>.json` に書く。結果には `peerResumeMarkers` / `peerResumeErrors` が付く。活性化で dsh が再起動した後、次の Host 起動で各マーカー付きセッションの最後のターンを確認し、中断（open / interrupted / disposed）かつそのターンがマーカーより新しくないなら、`resolveAgent` + `followup` で source `nixos-apply-resume` の中国語の継続メッセージを注入し `sessions.flush` する。ターンが正常完了または apply 呼び出し後に別ターンが始まっていればマーカーを捨てる。呼び出しセッションのメッセージは先に `op=apply-status` / `op=generations` を読むよう促す。対向セッションのメッセージは**別のセッション**が `nixos_apply --stage switch` を呼んだことによる再起動であること（呼び出しセッション id・ユニット・状態ファイル・flake ディレクトリ付き）を説明し、子プロセス / バックグラウンドタスク / サブエージェントが中断されたこと、副作用のある操作を再試行する前に既に反映されていないか確認すること、タスクが今回の活性化に依存する場合のみ `apply-status` / `generations` を読むことを促す。subagent セッションと失敗した引渡しはマーカーを書かない。プラグイン設定 `applyResume`（既定 `true`）で無効化、`applyResumeDelayMs`（既定 `1500`）で起動後スキャンの遅延を制御。また、引渡し成功後から dsh が実際に再起動されるまでの間、`applyResumePeerSyncMs`（既定 `500`）ごとに再列挙してマーカーを補写し（seq が進めば更新）、`applyResumePeerSyncWindowMs`（既定 10 分）続ける——引渡し後に実行を開始したセッションも対象になる。期限切れまたはプラグインのアンロードで停止する。

変更を伴うメンテナンス（`nix store gc`、`nix store optimise` は `nixos_shell(sudo=true, justification=...)`、システム設定適用は `nixos_apply`）— 昇格には常に明示的な justification が付く。

## 組み込みツール技能（tool-skills）

このプラグインパッケージは**自前の各ツール**のために内蔵の「ツール適応層」技能を同梱する（`packages/dsh-nixos-shell/tool-skills/`、適用時に `lib/tool-skills.js` / `@kihara777/dsh-nixos-shell/tool-skills` が登録。nixos-mode に搭載され fuli-mode / 掌灯模式へ継承）。汎用技能の本体（`skills/` ツリー）は**従来どおり配布**され、適応層はツールの駆動方法・境界・反例と、どの汎用技能を読むべきかだけを示す：

| ツール | 内蔵適応技能 | 対応する汎用中核技能 |
|--------|--------------|----------------------|
| `nixos_shell` | `nixos-shell` | `nixos-modern-cli`、`nixos-garbage-cleanup`、`nixos-specialisation-tuning`、`recover-nixos-config` |
| `nixos_cli` | `nixos-cli` | `nixos-modern-cli`、`nixos-garbage-cleanup`、`nixos-specialisation-tuning` |
| `nixos_apply` | `nixos-apply` | `nixos-modern-cli`、`nixos-specialisation-tuning`、`recover-nixos-config` |

いずれかのツールの `SKILL.md` 欠落、frontmatter の `name` 不一致、未登録の技能ディレクトリがあると apply は即座にエラーを投げる（黙って降格しない）。

## アーキテクチャ

```
nixos-shell プラグイン
├─ nixos_shell ── ローカル: ctx.subprocess（PATH 注入 + スピル/タイムアウト）
│                └─ sudo: Unix ソケット → nixkits-sudo@.service（root、systemd ソケット活性化）
└─ nixos_cli ──── 読み取り専用ローカル実行（systemctl / profile シンボリックリンク / journalctl / 設定ファイル走査）
```

sudo デーモンは systemd ソケット活性化の root 実行器（`nixkits-sudo-exec.js`、プラグインに同梱）：接続ごとに 1 リクエストの JSON プロトコル（v3：クライアントはリクエスト 1 行を書き接続を開いたまま保持、デーモンは先頭行で実行を開始し完了時に応答を返して終了。リクエスト後の入力行はすべて明示的取消 — 子プロセスの**プロセスグループ全体**へ SIGTERM、猶予後に SIGKILL。シェル包装のみ殺すとパイプ書き込み端を継承した孤児孫プロセスが残りデーモンが応答不能になるため — これが `job_kill` の帯内取消機構）。**断絶は取消ではない**：rebuild の活性化段階で dsh サービスが再起動して接続が切れるが、断絶＝取消として扱うと switch が活性化の途中で殺され部分活性化状態が残る。よって対向消失時は子プロセスが分離状態で完了まで走り続ける（デーモン側上限 6 時間、rebuild コマンドは自動でこの上限を使用）。アクセス制御はソケットファイル（dsh サービスユーザー所有、`0600`）。PATH マージ順は継承 env が先、明示的 NixOS profile PATH が後（テンプレートユニットの systemd 既定 PATH は基本 store パスのみ）。

### rebuild / dsh 再起動の自動分離

`nixos_shell` は `nixos-rebuild` / `nixos apply` / `systemctl restart dsh` コマンド（`sudo: true`）を認識し、`systemd-run --collect` の一時ユニット（独立 cgroup）で実行するよう自動ラップする。呼び出しは即座にユニット名を返す（結果の `detachedUnit`）。理由：これらをデーモン経由で実行すると、コマンドが引き起こす dsh 再起動や socket 停止が呼び出しチェーン自身（@ インスタンスと子プロセスは同一 cgroup、または harness プロセスが本呼び出しの宿主）を殺し、活性化途中で死に socket が自動復旧できず、呼び出し結果も失われる。分離実行ならプロセスは完走する。進捗は `nixos_cli op=journal unit=nixkits-rebuild-<id>`、結果は `nixos_cli op=generations` で確認。

（`nixos_apply` の switch が返すフィールドは `detachedUnit` ではなく `unit`。）分離呼び出しの結果は**ビルドの成否を主張しない**：`detached: true` + `detachedUnit` + `note` を返し `exitCode` は `null`（systemd-run は引き継ぎのみ——引き継ぎ成功はビルド成功ではない）。実際の結果は必ず journal/generations で検証する。

モジュール側は「安定マウントポイント」（dsh.md 参照）でこれに連携する：プラグインパッケージの更新は dsh/sudo のユニット内容をもはや変えないため、通常の rebuild は何も再起動しない。プラグイン更新は明示的な `systemctl restart dsh`（同じく自動分離）で反映し、sudo 実行器は接続ごとに生成されるため新規接続は自動的に新スクリプトを使用する。

sudo ソケットは apply 時ではなく**呼び出し時**に検証する：rebuild の活性化中は socket が一時的に消えるため、その窓で起動したセッションが `sudo` パラメータを恒久的に失うことはない——socket 復旧後はそのまま使える。

## 使い方

`nixkits.dsh` モジュールによる宣言的インストールを推奨（node_modules 注入 + コンポジション行生成）：

```nix
{
  nixkits.dsh = {
    sudo.enable = true;                 # sudo デーモンを配備し NIXKITS_SUDO_SOCKET を注入
    plugins.packages = [{
      package = pkgs.dsh-nixos-shell;
      id = "nixos-shell";
      name = "@kihara777/dsh-nixos-shell";
    }];
  };
}
```

ツール呼び出し：

```
nixos_shell(command = "nix flake check", tools = ["git" "jq"])

# 変更を伴うメンテナンス：sudo デーモン経由で root 実行
nixos_shell(command = "nixos-rebuild switch --flake /etc/nixos", sudo = true, justification = "...")

nixos_cli(op = "capabilities")
nixos_cli(op = "journal", unit = "dsh", lines = 30)
nixos_cli(op = "audit-store-paths")
```

## 配布するモード

本パッケージは 2 つの **Agent プリセット（モード）** を同梱する。両者の挙動・コンポジション構造・persona 行 schema・派生保守ルール・インストール断片は、それぞれの独立ドキュメントにある：

| モード | id | 説明 | ドキュメント |
|------|-----|------|------|
| NixOS模式 | `nixos` | ホスト検証 + `nixos_shell` / `nixos_cli` + 開発プロンプト | [modes/nixos.md](modes/nixos.md) |
| 狐莉模式 | `fuli` | NixOS模式から派生；文書 / 日誌 / 更新チェック技能 + 維護ワークフロー、および `rea-mcp` による REA MCP サービス橋渡し（本セッション限定） | [modes/fuli.md](modes/fuli.md) |

両者はいずれもモジュールが `nixkits.dsh.presets.nixosMode` / `presets.fuliMode` を通じて **patch 行として** プロファイルの `cordis.patch.yml` へ発行する（dsh 0.2.0 以降 `$DSH_HOME/.agent-presets/<id>` へは何も書かない）：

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

ゲート入口はパッケージ内サブパス `@kihara777/dsh-nixos-shell/nixos-gate` で、プリセットのコンポジションでのみマウントされ、グローバルセッションには影響しない。第三のモード「新聞三要素模式」は**本パッケージでは配布されず**、独立パッケージ `dsh-preset-news-three-elements` が提供する —— [modes/news-three-elements.md](modes/news-three-elements.md) を参照。

