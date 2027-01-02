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
  version = "0.4.0-rc.1.1";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-api-balance";
    rev = "76e066d9716ac4d146076ff3cb9e37154b6e2149";
    hash = "sha256-zty3pNZ6V/HrkXyojZubouaJogpwyc/QxwTLpko7fGs=";
  };

  # dsh ecosystem packages declare peers against same-release prereleases;
  # the plugin resolves those peers from the host dsh tree at runtime.
  # Lock generation and install both need the legacy resolver.
  npmFlags = [ "--legacy-peer-deps" ];

  # Pure JS plugin (lib/index.js + lib/client.js committed); no build script.
  dontNpmBuild = true;

  npmDepsHash = "sha256-QwjOR8Y8jpDa66GZOGGmn6GHC0KIwA/AOPqn9E2wOxg=";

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
