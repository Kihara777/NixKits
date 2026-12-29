# NixKits

[中文](../README.md) | [English](README.en.md) | 日本語  | [偽中国語](README.pcn.md)

NixKits — ソフトウェア、パッチ、NixOS モジュール、AI コーディングアシスタントスキルのコレクション。

## 追加

```nix
# リモート
inputs.nixkits.url = "github:Kihara777/NixKits";

# ローカル
inputs.nixkits.url = "git+file:///path/to/NixKits";
```

## ソフトウェア

プラットフォーム対応は二種類に分かれる：大半のパッケージは `lib.platforms.all` を宣言（プラットフォーム制限なし）し、上流バイナリやモジュールの制約を受けるもの（`codewhale`、`godot-ai`、`rea`）は Linux 限定である。アーキテクチャ対応もパッケージごとに異なる — 各パッケージ文書のビルドバッジを参照。

| ソフトウェア | 説明 | ドキュメント |
|---|------|------|
| bili-agent | AI エージェント向け Bilibili CLI（`bili`：コマンドごとに JSON ひとつ、対話なし） | [docs/ja/bili-agent.md](ja/bili-agent.md) |
| blender-mcp | Blender 向け MCP サーバー（自然言語による Blender 操作） | [docs/ja/blender-mcp.md](ja/blender-mcp.md) |
| codewhale | DeepSeek V4 端末コーディングエージェント | [docs/ja/codewhale.md](ja/codewhale.md) |
| dsh | DeepSeek Harness（DSH）— すべてがプラグイン | [docs/ja/dsh.md](ja/dsh.md) |
| dsh-alpha | DeepSeek Harness（DSH）— アルファ開発チャネル（0.4.0-rc.1） | [docs/ja/dsh.md](ja/dsh.md) |
| godot-ai | Godot エンジン向けの MCP サーバーと AI ツール | [docs/ja/godot-ai.md](ja/godot-ai.md) |
| kitsfmt | Nix フォーマッタ（AST ソート + ベストプラクティス自動修正） | [docs/ja/kitsfmt.md](ja/kitsfmt.md) |
| opencode-telegram | OpenCode 向け Telegram Bot クライアント | [docs/ja/opencode-telegram.md](ja/opencode-telegram.md) |
| rea | リバースエンジニアリング用 CLI と MCP サーバー——agent でアプリの挙動からネイティブバイナリまで（静的解析に外部エンジン不要） | [docs/ja/rea.md](ja/rea.md) |
| ruyi<br>ruyi-beta<br>ruyi-alpha | RuyiSDK パッケージマネージャ（RISC-V 開発ツール）<br>stable 0.54.0 · beta 0.55.0-beta.20261120 · alpha 0.56.0-alpha.20261123 | [docs/ja/ruyi.md](ja/ruyi.md) |

## プラグイン

DeepSeek Harness（DSH）コンポーネントはソフトウェアと分けて掲載する（マウント方法は [docs/ja/dsh.md](ja/dsh.md)）：

| プラグイン | 説明 | ドキュメント |
|------------|------|--------------|
| dsh-nixos-shell | NixOS 操作統合（`nixos_shell` 実行器 / ツールブートストラップ / sudo デーモンルーティング、`nixos_cli` 読取専用診断、`nixos_apply` 二段階設定適用、加えて 3 ツール向け内蔵ツール適応技能） | [docs/ja/dsh-nixos-shell.md](ja/dsh-nixos-shell.md) |
| dsh-api-balance | API 使用量残高——webui の使用量リング（送信ボタン左）に「用量 / 残高」タブ切替を追加。残高・当日 / 当月 / 30 日消費とチャートを表示。プラットフォームトークンはデフォルトで本機ブラウザのログイン状態から自動スキャン取得（手動接続はフォールバック）。**独立[リポジトリ](https://github.com/Kihara777/dsh-api-balance)へ移転済み。本リポジトリは宣言的インストール用の薄いラッパーパッケージ（安定版は npm 固定、unstable は main からビルド）を保持** | [docs/ja/dsh-api-balance.md](ja/dsh-api-balance.md) |
| dsh-gemini-api | Gemini マルチモーダル委譲——ユーザー同意後にテキスト/画像/音声/動画/PDF の理解、画像/動画/音楽生成、3D（Gemini サブエージェント + Blender）を Google Gemini / AI Studio へ委譲。**独立[リポジトリ](https://github.com/Kihara777/dsh-gemini-api)へ移転済み。本リポジトリは宣言的インストール用の薄いラッパーパッケージを保持** | [docs/ja/dsh-gemini-api.md](ja/dsh-gemini-api.md) |
| dsh-linghu | DSH プラグイン「玲狐」：共有 linghud サービス経由で Linglong Host を制御——linghu-qt の各ページに対応した情報/設定/テストの 3 種ツール、ローカルアシスタント「玲狐お嬢様」、Linglong 検出とリモート接続（socket / TCP / SSH トンネル）、内蔵スキル。**ソースは[独立リポジトリ](https://github.com/Kihara777/msfox-linghu)にあり、本リポジトリは薄いラッパーパッケージを保持** | [dsh-plugin](https://github.com/Kihara777/msfox-linghu/tree/main/dsh-plugin) |

> **DSH プラグイン索引**：NixKits の DSH プラグインは format 1 の索引として DSH の Discover ページから利用できます：<https://kihara777.github.io/NixKits/index.json>（ソース `site/index.json`、gh-pages へ自動公開）。現在収録している直接インストール可能な bundle は `@kihara777/dsh-api-balance`、`@kihara777/dsh-gemini-api`、`@kihara777/dsh-linghu` と `@kihara777/dsh-preset-news-three-elements`（新闻三要素模式の bundle 形態）。`dsh-nixos-shell` など NixOS モジュールでのみ注入するプラグインは索引に含まれません。

## モード

Agent プリセット（セッション形態）はプラグインと同級で、それぞれ独立したドキュメントを持つ：

| モード | id | 説明 | 配布方式 | ドキュメント |
|------|-----|------|---------|------|
| NixOS模式 | `nixos` | 初期化時に NixOS ホストを検証（非 NixOS は全リクエスト拒否）；`nixos_shell`/`nixos_cli`/`nixos_apply`、3 個の内蔵ツール適応技能、NixOS 開発プロンプトを読み込む | dsh-nixos-shell パッケージ内、patch 行 | [docs/ja/modes/nixos.md](ja/modes/nixos.md) |
| 狐莉模式 | `fuli` | NixOS模式から派生；**コミュニティへ下放する能力の境界**——保守／文書／更新確認／上流貢献／自己保守の各技能と二層の保守プロンプトを注入し、`rea-mcp` で REA の MCP サーバーを本セッションへ接続する（約 207 個の `mcp__rea__*`、本セッションのみ可視） | dsh-nixos-shell パッケージ内、patch 行 | [docs/ja/modes/fuli.md](ja/modes/fuli.md) |
| 新聞三要素模式 | `news-three-elements` | 極簡模式から派生した**読取専用**の創作モード：「新聞三要素」は必ず揃う三人の主人公、素材優先（接続できないときだけ拒否）、素材共創は検索してから書き直す（検索が無ければ退稿）、技能パッケージをオンライン取得、開始時問答は三択、簡体中文以外は一律拒否 | **独立パッケージ** `dsh-preset-news-three-elements`（プラグイン索引から bundle としてもインストール可能） | [docs/ja/modes/news-three-elements.md](ja/modes/news-three-elements.md) |

> 最初の二つ（NixOS模式 / 狐莉模式）は dsh-nixos-shell パッケージに同梱され、`nixkits.dsh.presets.nixosMode` / `.fuliMode` がそれぞれの `preset.patch.yml` を patch 行としてプロファイルの `cordis.patch.yml` へ併合する（dsh 0.2.0 以降は**ディレクトリをコピーしない**）；新聞三要素模式は独立パッケージ `dsh-preset-news-three-elements` が配布し、`nixkits.dsh.presets.newsThreeElements` がその `share/dsh-agent-presets/news-three-elements` を `$DSH_HOME/.agent-presets/` へ組み立てて、その patch 行の相対パス解決に供する。詳細は [docs/ja/dsh.md](ja/dsh.md) の「モード」節を参照。

## 開発

`nix develop` で即利用可能。まずレジストリを追加：

```bash
nix registry add nixkits github:Kihara777/NixKits
```

| 環境 | コマンド | 文書 |
|-----------|------|------|
| opencode | `nix develop nixkits#opencode` | [ja/opencode-devshell.md](ja/opencode-devshell.md) |
| ruyi | `nix develop nixkits#ruyi` | [ja/ruyi-devshell.md](ja/ruyi-devshell.md) |
| ruyi-beta | `nix develop nixkits#ruyi-beta` |  |
| ruyi-alpha | `nix develop nixkits#ruyi-alpha` | |

## パッチ

スタンドアロンオーバーレイ。`default` には含まれない：

| パッチ | 説明 | ドキュメント |
|------|------|------|
| rcc-fix | asusctl の 2-in-1 デバイス体験を修正 | [docs/ja/rcc-fix.md](ja/rcc-fix.md) |
| asusd-pd-profile | 電源種別でプラットフォームプロファイルを選択（USB-C PD と原生 AC を区別） | [docs/ja/asusd-pd-profile.md](ja/asusd-pd-profile.md) |
| asusd-thermal-guard | 温度監視：過熱時にプロファイルを降格し、冷却後に復帰 | [docs/ja/asusd-thermal-guard.md](ja/asusd-thermal-guard.md) |
| comfyui | ComfyUI の ROCm 統合（GFX override / デバイス権限 / カーネルパラメータ） | [docs/ja/comfyui.md](ja/comfyui.md) |
| efl-cross-fix | efl クロスコンパイルのコード生成ツール不足を修正 | [docs/ja/efl-cross-fix.md](ja/efl-cross-fix.md) |
| breeze-black | Plasma 6 高コントラスト Breeze Black アクセシビリティテーマ | [docs/ja/breeze-black.md](ja/breeze-black.md) |
| codewhale-sudo | overlay — codewhale v0.9.0 以降で阻まれた sudo 機能を復元（ptrace インターセプター） | [docs/ja/codewhale-sudo.md](ja/codewhale-sudo.md) |

> ⚠️ パッチは overlay であり、上流の nixpkgs パッケージを変更するもので、独立したビルドではありません。そのためバイナリキャッシュに含まれません。


## スキル

AI コーディングアシスタント向け：

> 本プロジェクトのスキルは主に中国語ユーザーと中国のオープンソースモデルを対象としています。すべての SKILL.md は中国語で記述されています。

| スキル | 説明 | ドキュメント |
|------|------|------|
> ⚠️ **Claude Code** は nixkits-skills インストール対象から削除されました。ユーザーデータに基づく国籍推論を実装し、セキュリティ境界を越えています。詳細は [nixkits-skills 文書](ja/skills/nixkits-skills.md) を参照。
| news-three-elements | 本物の通信社報道形式でロシア風速報を捏造——「報道三要素」とは必ず揃う三人の主人公、バランニコフ・ユディンツェフ・ブヤノフを指す（遊技機構ネタ + 素材優先の拒否サービス） | [docs/ja/skills/news-three-elements.md](ja/skills/news-three-elements.md) |
| nix-flake-update-check | **汎用**：任意の nix flake リポジトリの上流更新をチェックして自動更新（ビルダー別 hash フロー / flake.lock / パッチ内蔵版 / nixpkgs ドリフトの罠） | [docs/ja/skills/nix-flake-update-check.md](ja/skills/nix-flake-update-check.md) |
| nixkits-check-updates | NixKits 更新アダプタ層：四言語ドキュメント、プラグイン一覧、メンテナンスログ、過去の事故教訓（nix-flake-update-check に依存） | [docs/ja/skills/nixkits-check-updates.md](ja/skills/nixkits-check-updates.md) |
| nixkits-package-upstream | NixKits 上流貢献アダプタ層（読取専用）：実現可能性台帳、許諾缺口の処置、四言語同期（upstream-audit に依存） | [docs/ja/skills/nixkits-package-upstream.md](ja/skills/nixkits-package-upstream.md) |
| nixkits-dsh-plugin-release | NixKits DSH プラグイン公開監査（読取専用）：テスト/WCAG/パッケージング/tag/npm/Release/索引/ローカル配置の就緒度と阻害項 | [docs/ja/skills/nixkits-dsh-plugin-release.md](ja/skills/nixkits-dsh-plugin-release.md) |
| nixkits-skills | NixKits スキルインストーラー（ローカル/オンライン） | [docs/ja/skills/nixkits-skills.md](ja/skills/nixkits-skills.md) |
| upstream-audit | **汎用**：自前で梱包したソフトウェアを上流 nixpkgs へ提出（評価 → 監査 → dry-run → 実施。AI 貢献政策と by-name 要求を含む） | [docs/ja/skills/upstream-audit.md](ja/skills/upstream-audit.md) |
| nixos-modern-cli | NixOS モダン CLI ガイド（AI モデル向け） | [docs/ja/skills/nixos-modern-cli.md](ja/skills/nixos-modern-cli.md) |
| agent-self-maintenance | エージェント自己保守の六つの仕組み：日記ゲート、開始時の照合、事実検査、自己観察、自己検査受領書、長タスクの結末（stay-or-not） | [docs/ja/skills/agent-self-maintenance.md](ja/skills/agent-self-maintenance.md) |
| nix-packaging | ゼロからのパッケージ化：四層の受入、来源別の分岐、hash の二段階、本リポジトリの約束と罠 | [docs/ja/skills/nix-packaging.md](ja/skills/nix-packaging.md) |
| recover-nixos-config | 削除された /etc/nixos 設定を Nix store から復元 | [docs/ja/skills/recover-nixos-config.md](ja/skills/recover-nixos-config.md) |
| translate-pseudocn | 偽中国語翻訳（日本語→仮名除去＋語順変換） | [docs/ja/skills/translate-pseudocn.md](ja/skills/translate-pseudocn.md) |
| write-maintenance-log | NixKits 仕様に沿った MAINTENANCE.md エントリの作成（ソフトウェア更新 + バグ修正） | [docs/ja/skills/write-maintenance-log.md](ja/skills/write-maintenance-log.md) |
| write-project-docs | 任意のプロジェクトに NixKits スタイルの多言語ドキュメントを作成 | [docs/ja/skills/write-project-docs.md](ja/skills/write-project-docs.md) |
| nixos-specialisation-tuning | NixOS の specialisation 面を設計し、ユニファイドメモリ機器で llama.cpp を最適化 | [docs/ja/skills/nixos-specialisation-tuning.md](ja/skills/nixos-specialisation-tuning.md) |
| nixos-garbage-cleanup | NixOS ディスク整理：既定キーワードは対話的棚卸し・多選・確認・詳細レポート、既定キーワード前に 模拟/只读/测试 を付けるか `dey-run` で読取専用予演 | [docs/ja/skills/nixos-garbage-cleanup.md](ja/skills/nixos-garbage-cleanup.md) |
| llama-cpp-performance-tuning | llama.cpp ローカル推論の性能調整：prefill/decode/並発の三隘路、実測パラメータ地図、MTP 甘点、帯域計算、並発吞吐 | [docs/ja/skills/llama-cpp-performance-tuning.md](ja/skills/llama-cpp-performance-tuning.md) |

## 廃止済み

かつて維持し、現在は廃止したプロジェクト（廃止理由と代替手段を含む）は
[DEPRECATED.md](DEPRECATED.ja.md) に索引している。

## クレジット

- **狐莉 (キツのり)** — 作成と保守
- **小爪 (キツのめ)** — 設計・開発 feat. DeepSeek V4.1 Flash
- **小小爪 (キツのめ)** — ハードウェア推論インフラ feat. llama-cpp-rocm: DeepSeek-V4-Flash-Vision-Exp (UD-IQ3_S)

> [!NOTE]
> 关于 DeepSeek Harness (DSH) 生态 —— 小爪与小小爪使用 dsh-nixos-shell 插件，以及 NixOS模式 / 狐莉模式 Agent 预设武装了自己☆

## ライセンス

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](https://github.com/the-shop/mitnc/blob/v1.1/LICENSE)

[MITNC-1.1](../LICENSE)（MIT + No Capture License）

セキュリティポリシー（**評価済みの外部報告一覧**を含む——解決済みの誤検出は再受理しません）は [`SECURITY.md`](../SECURITY.md) を参照。
