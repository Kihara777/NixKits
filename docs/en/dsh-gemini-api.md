# dsh-gemini-api

[中文](../zh/dsh-gemini-api.md) | English | [日本語](../ja/dsh-gemini-api.md) | [偽中国語](../pcn/dsh-gemini-api.md)

Gemini multimodal delegation plugin for DeepSeek Harness — sends multimodal tasks to Google Gemini / AI Studio after user approval.

> **This project has moved to its own repository**: <https://github.com/Kihara777/dsh-gemini-api>
>
> **The full documentation lives in the new repository**: <https://github.com/Kihara777/dsh-gemini-api>
>
> This page keeps only the section unique to NixKits — **declarative installation**.

## Info

| Item | Value |
|------|-------|
| Source repository | <https://github.com/Kihara777/dsh-gemini-api> |
| Package name | `@kihara777/dsh-gemini-api` (not published to npm; channels are GitHub source + NixKits) |
| Type | DSH preset plugin (tools + embedded skill) |
| Version | `1.1.0` |
| License | MITNC-1.1 |
| Role in NixKits | Thin wrapper package for declarative installation; does not host source |

## Installation

### Option A: `dsh plugin add` (native DSH)

```bash
dsh plugin --profile web add github:Kihara777/dsh-gemini-api
```

### Option B: declarative (NixOS module, unique to this page)

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-gemini-api;
    id = "gemini-api";
    name = "@kihara777/dsh-gemini-api";
    # optional config: enabled / defaultModel / allowedModels / models / outputDir / retry / budget / usageLog ...
  }];
}
```

> ⚠️ Do not combine with option A — both register the same entry id.

## Updating the thin wrapper

`packages/dsh-gemini-api.nix` pins one `rev` and one `hash` (source tree) from the new repository.
Update both when upgrading; the general flow is in the `nix-flake-update-check` skill.

## Features

- `gemini_analyze`: direct Gemini API analysis of text / images / audio / video / PDF; large files use the Files API
- `gemini_generate`: generate images / video / music; image and video accept aspect ratio, resolution and duration options
- `gemini_delegate`: ask the user, then start a Gemini 4 subagent (3D via Blender scripts); only that child skips a second consent prompt
- Authorization: root calls use `askTimed` (120s pending sends nothing); error taxonomy and bounded retries; JSONL usage ledger and configurable budget guards
- Built-in `gemini-multimodal` skill: triggers, consent, failures, and result evaluation
- DSH-native settings page: after a profile-level install (plugin index / `dsh plugin add`), configure the API key, models and endpoint on **Plugins → Gemini API** in Web (volatile live updates; preset mounts show no page)
