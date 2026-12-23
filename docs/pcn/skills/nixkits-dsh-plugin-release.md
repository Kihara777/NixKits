# nixkits-dsh-plugin-release (技能)

[中文](../../zh/skills/nixkits-dsh-plugin-release.md) | [English](../../en/skills/nixkits-dsh-plugin-release.md) | [日本語](../../ja/skills/nixkits-dsh-plugin-release.md)  | 偽中国語

> NixKits DSH plugin 公開監査（只読取）：版本、test、WCAG、packaging、tag / release branch、npm、GitHub Release、NixKits 同期、本地配置 確認、公開可 / 不可 結論 出力。書込操作 本層 含 不。

## 基本情報

| 項目 | 値 |
|------|-----|
| 種別 | 符号化代理技能 |
| 路 | `skills/nixkits-dsh-plugin-release/SKILL.md` |
| 配布 | `skills/` 樹 埋込；狐莉模式 `maintenance-skills` 既定登録（排除表 無） |
| 書込 | **無**（実際公開 掌灯模式 私有公開適配層 担当） |

## 機能

- **現状測定**：`git fetch`、状態、HEAD 與 origin/main、前回 tag 以降 全 commit 一覧
- **版本 與 metadata**：`package.json`、`package-lock.json`、`engines`、`peerDependencies`
- **test 與 産物**：`npm test`、WCAG 報告 hash、`npm pack`、`publish --dry-run`、一時 dir 既定 install、`npm audit`
- **tag / release branch**：annotated tag 参照先 與 release branch 最終 commit 指向。遅延 阻害項
- **文書 與 事実**：四語言 版参照、公開説明 私有 local 内容 含 不、platform 表現 中立、検証記録 実範囲 一致
- **NixKits 側**：安定版 version/URL/hash、不安定版 rev、`site/index.json`、gh-pages、四語言文書
- **外部 channel**：npm `dist-tags`、GitHub Release、issue 状態
- **本地配置 証拠**：有効化 `done exit=0`、世代、`ExecMainStartTimestamp`、`/run/dsh/current`、稼働 plugin 版
- **出力**：公開可 / 不可 / 条件付 結論、阻害項、非阻害助言、user 判断事項、反転条件

## 使用

DSH plugin 公開（特 NixKits 経路）検討時 読込。**報告 迄 只読取**：commit / push、tag 変更、`npm publish`、GitHub Release、NixKits 包 編集、本地再構築 不。

実際公開 掌灯模式 私有公開適配層（対話式質問 + 公開報告 + 実公開 flow）使用。
