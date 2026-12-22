{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
}:

# Bleeding-edge wrapper for dsh-api-balance ("用量环") — built from the GitHub
# main branch, NOT from npm.  The stable wrapper in packages/dsh-api-balance.nix
# pins the published npm tarball instead; this one exists for local use and
# people who want the latest main changes.  Update {`rev`, `hash`, `npmDepsHash`}
# when refreshing (same flow as the previous wrapper; see nix-flake-update-check).

buildNpmPackage (finalAttrs: {
  pname = "dsh-api-balance-unstable";
  version = "0.3.0-rc.4.1";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-api-balance";
    rev = "fbfc5fad45b6211482b522f5e9bc46b0b42ad7fa";
    hash = "sha256-5xs2sOZwLCuc7qez6sNZB1Cc2Inz+IxY93ANy0PbCTU=";
  };

  # dsh ecosystem packages declare peers against same-release prereleases;
  # the plugin resolves those peers from the host dsh tree at runtime.
  # Lock generation and install both need the legacy resolver.
  npmFlags = [ "--legacy-peer-deps" ];

  # Pure JS plugin (lib/index.js + lib/client.js committed); no build script.
  dontNpmBuild = true;

  npmDepsHash = "sha256-aTGpABdYx6GNhgt91rCKg0ehpo6BtYAUhZckADPAG/4=";

  meta = {
    description = "用量环 — DeepSeek Harness 的 API 用量余额插件（unstable，从 main 构建）：用量圆环弹出面板显示余额、用量明细、图表与状态，并支持本地 Breeze 语音";
    homepage = "https://github.com/Kihara777/dsh-api-balance";
    license = {
      shortName = "MITNC-1.0";
      spdxId = "LicenseRef-MITNC-1.0";
      fullName = "MIT + NO CLAUDE License 1.0";
      url = "https://github.com/the-shop/mitnc/blob/main/LICENSE";
    };
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
})
