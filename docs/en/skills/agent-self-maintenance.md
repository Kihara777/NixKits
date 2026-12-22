# agent-self-maintenance (Skill)

[中文](../../zh/skills/agent-self-maintenance.md) | English | [日本語](../../ja/skills/agent-self-maintenance.md)  | [偽中国語](../../pcn/skills/agent-self-maintenance.md)

> Six small mechanisms that can fail, so an AI coding assistant keeps maintaining its own memory.

## Info

| Item | Value |
|------|-------|
| Type | Coding Agent Skill |
| Path | `skills/agent-self-maintenance/SKILL.md` |
| Applies to | Any repository with a `journal/` and a self-check script |

## The six mechanisms

| Mechanism | Criterion | Boundary |
|---|---|---|
| Journal gate | A commit happened but today's journal entry was not touched → remind once | Silent when not configured |
| Journal catchup | Reads receipt / journal / facts; ok / red / stale never merged | "Never ran" must be said |
| Facts check | Every fact carries a probe; `unverifiable` is a third state | Data stays in the repository |
| Self-observation | What she said / what I measured / uncertain, recorded separately | Entries carry dates and evidence |
| Selfcheck receipt | Five states, only `ok` is quiet | The receipt is not committed |
| Long-task outcome (stay-or-not) | Outcome lands on disk: status goes from `running` to `done` + `exit=N` | Verify file changes only; how you get woken is adapter-specific |

## Data ownership

Mechanisms travel, **data does not**: fact entries, observation entries and thresholds belong to each repository.

## Reference implementation

A private preset in this deployment (not distributed by this repository) is a complete implementation of these six mechanisms.
