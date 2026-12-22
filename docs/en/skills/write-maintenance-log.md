# write-maintenance-log (Skill)

[中文](../../zh/skills/write-maintenance-log.md) | English | [日本語](../../ja/skills/write-maintenance-log.md)  | [偽中国語](../../pcn/skills/write-maintenance-log.md)

> Write or update MAINTENANCE.md per NixKits conventions. Supports software updates, bug fixes, skill/doc changes, CI/CD changes and cross-repository subproject chained updates; syncs across all available languages.

## Auto-Discovery Contract

Language extension skills are discovered via the `translate-*` naming convention: scan `skills/translate-*/`, read each SKILL.md's frontmatter fields (`language_code` / `display_name` / `base_language`), and register them as available languages in the multi-language sync pipeline.

## Info

| Item | Value |
|------|-------|
| Type | Coding Agent Skill |
| Path | `skills/write-maintenance-log/SKILL.md` |

## Features

- Writes software update records (summary + commit ID table + version table)
- Writes bug fix records (summary + commit ID table)
- **The summary has exactly one layout (mandatory since 2026-10-05)**: a one-sentence headline, a blank line, then one or more `- ` items; one thing per item (an item may enumerate with commas or contain a subordinate clause), and **even a single-thing entry becomes a one-item list**
  - The **item count must match across languages** — one item short is a missed translation, one extra is padding
- **The shape rules are pinned as CI assertions** (`develop/check-maintenance-log.py`, run by `nix flake check`): **at least one `- ` item per summary** (a prose summary fails), zh summary ≤ 400 characters in total, matching item counts across languages, and note blocks that are single-line with an in-language marker. **Translations have no length gate** — Chinese, English and Japanese differ in information density (measured literal ratios, median: en 1.87, ja 1.17, pcn 1.03), so they are judged by a density-matched ratio
- **Writes cross-repository chained-update records**: the main repo's entry records only the thin-wrapper coordinate change (`rev` / hash) and **links to the corresponding entry section in the sub-repo**; the sub-repo's entry records its own full version change — the two differ and are not duplicates
  - Anchor derivation: ISO 8601 timestamp **lowercased → delete every non-alphanumeric character except `-` `_`** (so `:` and `+` disappear and the time joins, existing `-` are kept; e.g. `2026-09-17T11:21:34+09:00` → `2026-09-17t1121340900`)
- Sync across all available languages (auto-discovered via translate-* skills)
- Auto-extracts summary from preceding skill (update check; nixkits-check-updates for NixKits) or git commit message
- Unified format: ISO 8601 precise time, LIFO order, omit unchanged hashes

## Entry Points

- **Record Fix**: auto-called after software updates, or on "record this fix" / "记入维护记录"
- **Update Log**: on "update maintenance log" / "补全维护记录" — scans git history for missing records and backfills

## Usage

Activated automatically after software updates, or on user request to record a fix.