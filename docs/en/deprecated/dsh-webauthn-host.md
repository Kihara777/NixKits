# dsh-webauthn-host (retired)

[中文](../../zh/deprecated/dsh-webauthn-host.md) | English | [日本語](../../ja/deprecated/dsh-webauthn-host.md) | [偽中国語](../../pcn/deprecated/dsh-webauthn-host.md)

[← Retired projects index](../../../DEPRECATED.md)

**Status**: retired (2026-12-30)
**Former location**: `packages/dsh-webauthn-host.nix` + `overlays/default.nix` + `flake.nix`
**Now**: package and references removed; the `/etc/nixos` passkey plugin and passkeyProxy are gone too

## What it solved

WebAuthn device binding: two Host routes `/api/passkey` and `/api/passkey-bind`,
a sidebar entry on the Web side, credentials in
`/home/kix/.dsh/passkey-credentials.json`.

## Why it can be retired

The new **ajar** suite is verified on the VPS (2026-12-30: three consecutive runs
with `ready=complete`, `title=DeepSeek Harness`). Remote access now goes through
ajar (host confirmation + client key + channel binding); WebAuthn is no longer
needed as a second way in.

## How to configure after retirement

- Remove `passkeyProxy.port = 8899;` and the
  `{ package = pkgs.dsh-webauthn-host; id = "passkey"; ... }` block from
  `/etc/nixos/system/software/dsh.nix`.
- `pkgs.dsh-webauthn-host` no longer exists.
- Note: the 2026-12-30 edit **did not rebuild the system** (per the constraint of
  that day); it takes effect on the next rebuild.
