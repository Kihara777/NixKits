# nixkits-dsh-plugin-release (Skill)

[中文](../../zh/skills/nixkits-dsh-plugin-release.md) | [English](../../en/skills/nixkits-dsh-plugin-release.md) | 日本語 | [偽中国語](../../pcn/skills/nixkits-dsh-plugin-release.md)

> NixKits の DSH プラグイン公開監査（読取専用）：バージョン、テスト、WCAG、パッケージング、tag / release ブランチ、npm、GitHub Release、NixKits 同期、ローカル配置を確認し、公開可 / 不可の結論を出す。書込み操作は本層に含めない。

## 基本情報

| 項目 | 値 |
|------|-----|
| 種別 | Coding Agent Skill |
| 経路 | `skills/nixkits-dsh-plugin-release/SKILL.md` |
| 配布 | `skills/` ツリーに埋め込み。狐莉モードの `maintenance-skills` で既定登録（排除表に無い） |
| 書込み | **無し**（実際の公開は掌灯モードの私有公開適配層が担う） |

## 機能

- **現状測定**：`git fetch`、状態、HEAD と origin/main、前回 tag 以降の全コミット一覧
- **バージョンとメタデータ**：`package.json`、`package-lock.json`、`engines`、`peerDependencies`
- **テストと産物**：`npm test`、WCAG 報告ハッシュ、`npm pack`、`publish --dry-run`、一時ディレクトリでの既定インストール、`npm audit`
- **tag / release ブランチ**：annotated tag の参照先と release ブランチが最終コミットを指すこと。遅れは阻害項
- **文書と事実**：四言語の版参照、公開説明に私有ローカル内容を含めない、プラットフォーム表現は中立、検証記録は実範囲と一致
- **NixKits 側**：安定版 version/URL/hash、不安定版 rev、`site/index.json`、gh-pages、四言語文書
- **外部チャネル**：npm `dist-tags`、GitHub Release、issue 状態
- **ローカル配置の証拠**：有効化 `done exit=0`、世代、`ExecMainStartTimestamp`、`/run/dsh/current`、稼働プラグイン版
- **出力**：公開可 / 不可 / 条件付き結論、阻害項、非阻害助言、ユーザー判断事項、反転条件

## 使用

DSH プラグインの公開（特に NixKits 経路）を検討する時に読み込む。**報告までが読取専用**：commit / push、tag 変更、`npm publish`、GitHub Release、NixKits 包編集、ローカル再構築はしない。

実際の公開は掌灯モードの私有公開適配層（対話式質問 + 公開報告 + 実公開フロー）を使う。
