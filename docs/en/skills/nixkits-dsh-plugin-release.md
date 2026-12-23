# nixkits-dsh-plugin-release (Skill)

[中文](../../zh/skills/nixkits-dsh-plugin-release.md) | English | [日本語](../../ja/skills/nixkits-dsh-plugin-release.md)  | [偽中国語](../../pcn/skills/nixkits-dsh-plugin-release.md)

> NixKits DSH plugin release audit (read-only): checks version, tests, WCAG, packaging, tag / release branch, npm, GitHub Release, NixKits sync and local deployment; returns a ready / not-ready verdict. Write actions are not in this layer.

## Basic information

| Item | Value |
|------|-------|
| Type | Coding Agent Skill |
| Path | `skills/nixkits-dsh-plugin-release/SKILL.md` |
| Distribution | embedded in the `skills/` tree; registered by default via `maintenance-skills` in Fuli mode (not in the exclusion set) |
| Write actions | **none** (actual publishing belongs to the private release adapter layer in Lampkeeper mode) |

## Features

- **Measure first**: `git fetch`, status, HEAD vs origin/main, full commit list since the previous tag
- **Version and metadata**: `package.json`, `package-lock.json`, `engines`, `peerDependencies`
- **Tests and artifacts**: `npm test`, WCAG report hash, `npm pack`, `publish --dry-run`, default install in a temp dir, `npm audit`
- **Tag / release branch**: annotated tag peel and release branch must point to the final commit; lagging behind is a blocker
- **Docs and facts**: four-language version references, no private local content in public copy, neutral platform claims, validation scope matches actual testing
- **NixKits side**: stable package version/URL/hash, unstable rev, `site/index.json`, gh-pages, four-language docs
- **External channels**: npm `dist-tags`, GitHub Release, issue state
- **Local deployment evidence**: activation `done exit=0`, generation, `ExecMainStartTimestamp`, `/run/dsh/current`, running plugin version
- **Output**: ready / not-ready / conditional verdict, blockers, non-blocking advice, decisions for the user, falsification conditions

## Usage

Load when considering a DSH plugin release (especially the NixKits chain). **Read-only up to the report**: no commit / push, no tag changes, no `npm publish`, no GitHub Release, no NixKits package edits, no local rebuild.

Actual publishing uses the private release adapter layer in Lampkeeper mode (interactive questions + release report + real release flow).
