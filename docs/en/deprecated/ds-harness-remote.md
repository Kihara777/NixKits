# ds-harness-remote (retired)

[中文](../../zh/deprecated/ds-harness-remote.md) | English | [日本語](../../ja/deprecated/ds-harness-remote.md) | [偽中国語](../../pcn/deprecated/ds-harness-remote.md)

[← Retired projects index](../../../DEPRECATED.md)

**Status**: retired (2026-12-30)
**Former location**: `packages/ds-harness-remote.nix` + `overlays/default.nix` + `flake.nix`
**Now**: package removed; `/etc/nixos` stopped referencing it on 2026-11-28

## What it solved

The Host side of dsh-go (Android): register the local dsh at a Relay Server and
let the client open an encrypted channel via
`Noise_IK_25519_ChaChaPoly_SHA256` (0.6.8).

## Why it can be retired

`/etc/nixos` dropped it from the plugin list back on 2026-11-28 (it switched to its
own `dsh-webauthn-server`; dsh-go was temporarily left without a connection). Now
ajar is verified as well, so remote access has a scheme of its own (lodge + hatch +
clicker on the VPS).

## How to configure after retirement

- Nothing to configure; `pkgs.ds-harness-remote` no longer exists.
- dsh-go is temporarily unable to connect — the cost noted on 2026-11-28.
