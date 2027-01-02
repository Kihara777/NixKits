# Usage ring (dsh-api-balance)

[中文](../zh/dsh-api-balance.md) | English | [日本語](../ja/dsh-api-balance.md)  | [偽中国語](../pcn/dsh-api-balance.md)

API usage and balance plugin "Usage ring" for DeepSeek Harness — shows account balance, usage breakdown, charts and service status in the webui usage ring popover, with local Breeze voice alerts.

> **This project has moved to its own repository**: <https://github.com/Kihara777/dsh-api-balance>
>
> The full four-language documentation lives in the new repository: <https://github.com/Kihara777/dsh-api-balance#文档>
>
> This page keeps only the two sections unique to NixKits — **declarative installation** and **wrapper updates**.

## Basic Info

| Item | Value |
|------|-------|
| Source repository | <https://github.com/Kihara777/dsh-api-balance> |
| npm name | `@kihara777/dsh-api-balance` |
| Stable version | `0.4.0-rc.1.2` (version and release tag follow the current DSH release) |
| Type | DSH Host + Client plugin |
| License | MITNC-1.1 |
| Author | 狐莉和小爪 |
| Role in NixKits | Thin wrappers: stable pins the npm tarball; unstable builds from GitHub `main` |

Author: 狐莉和小爪. Developed by Kitsunori with accessibility assistance from Kitsunome (accessible development statement); the product UI completed a WCAG 2.2 AA self-audit (47 of 56 A/AA criteria pass, 9 not applicable), see the [plugin README](https://github.com/Kihara777/dsh-api-balance#accessibility-statement) and [audit report](https://github.com/Kihara777/dsh-api-balance/blob/main/docs/accessibility-audit.md).

## Install

### Route A: `dsh plugin add` (native DSH)

```bash
dsh plugin --profile web add @kihara777/dsh-api-balance@0.4.0-rc.1.2   # npm (recommended)
dsh plugin --profile web add github:Kihara777/dsh-api-balance        # GitHub main (unstable)
```

### Route B: declarative (NixOS module)

NixKits provides two wrapper packages:

- `pkgs.dsh-api-balance`: the **stable** package, pinned to the published npm tarball (`0.4.0-rc.1.2`), reproducible.
- `pkgs.dsh-api-balance-unstable`: the **unstable** package, built from a pinned commit on the plugin repository's `main` branch, not npm; intended for local use / early adoption.

```nix
{
  nixkits.dsh.plugins.packages = [{
    package = pkgs.dsh-api-balance;            # stable (npm-pinned)
    # package = pkgs.dsh-api-balance-unstable; # unstable (built from GitHub main)
    id = "api-balance";
    name = "@kihara777/dsh-api-balance";
    # config (optional):
    #   apiKeyEnv = "DEEPSEEK_API_KEY";   # credential-ref
    #   baseURL = "https://api.deepseek.com";
    #   browserScan = true;               # local browser auto-scan
    #   browserScanIntervalMs = 21600000; # scan throttle (default 6 h)
  }];
}
```

> ⚠️ **Do not combine with route A** — both register the same entry id and would duplicate it.

Besides injecting environment variables, `services.dsh-voice` declaratively generates `~/.config/dsh-api-balance/config.json` (`source: "nixos"`, mode 0600) when DSH starts as the plugin voice configuration; `services.dsh-voice.devMode = false` writes `devMode: false` to force-disable the plugin hidden developer mode (default true); any OS can hand-write the same schema. In external-service mode (including NixKits-generated config) the plugin shows only voice status, playback and cloned voice; the model default comes from `services.dsh-voice.breeze.model` or the config file.

## Updating the wrappers

- `packages/dsh-api-balance.nix`: stable wrapper; pins the npm tarball `version`, URL and `hash` (currently `0.4.0-rc.1.2`). Update all three together.
- `packages/dsh-api-balance-unstable.nix`: unstable wrapper; pins a `rev` on the plugin's `main` branch plus the source `hash` and `npmDepsHash`. Update all three together.
- General flow: `nix-flake-update-check` skill. Local use defaults to the unstable package.

## Feature overview

Full feature documentation lives in the [new repository](https://github.com/Kihara777/dsh-api-balance). Summary:

- **Balance**: DeepSeek's official `GET /user/balance` (API key auth)
- **Usage**: today / this-month / 30-day consumption (cost + tokens + per-model breakdown) with daily / monthly charts
- **Status**: DeepSeek service status and incidents (failures fall back to this page automatically)
- **Platform token**: auto-scanned from local browser sessions by default, manual connect as fallback
- **Voice**: local Breeze-TTS; external services come from the config file / environment (this repo's `services.dsh-voice` generates the same `config.json` and manages Breeze on NixOS; non-NixOS can hand-write the same schema); on non-NixOS Linux x64 the plugin can also download and manage the Breeze runtime itself; Model / Voice / Playback sub-tabs, official quantization variants and cloned voice, peak/off-peak and Chinese statutory-holiday pricing alerts
- **UI enhancements**: languages (zh / en / ja), peak-hour red theme, statutory-holiday themes (7 festival palettes), content-fitted panel width, Enter-to-newline toggle, fullscreen toggle in the 「…」 menu, previous/next question buttons, etc.
