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
  version = "0.3.0-rc.4.3";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-api-balance";
    rev = "e7a64c970bbb9bc23fc61698162926e58fb748fa";
    hash = "sha256-HVK9tTKUeK8t7K1FoAVSrhTvOzbJnpLn4ixXSmNWT+I=";
  };

  # dsh ecosystem packages declare peers against same-release prereleases;
  # the plugin resolves those peers from the host dsh tree at runtime.
  # Lock generation and install both need the legacy resolver.
  npmFlags = [ "--legacy-peer-deps" ];

  # Pure JS plugin (lib/index.js + lib/client.js committed); no build script.
  dontNpmBuild = true;

  npmDepsHash = "sha256-/vSoAM5Hu2Jr7oNuw3bu5rt2P2uaFJJwRqkirWdU+CA=";

  meta = {
    description = "用量环 — DeepSeek Harness 的 API 用量余额插件（unstable，从 main 构建）：用量圆环弹出面板显示余额、用量明细、图表与状态，并支持本地 Breeze 语音";
    homepage = "https://github.com/Kihara777/dsh-api-balance";
    license = {
      shortName = "MITNC-1.1";
      spdxId = "LicenseRef-MITNC-1.1";
      fullName = "MIT + No Capture License 1.1";
      url = "https://github.com/the-shop/mitnc/blob/v1.1/LICENSE";
    };
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
})
