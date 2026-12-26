{
  lib,
  stdenv,
  fetchurl,
}:

# Stable wrapper for dsh-api-balance ("用量环") — locked to the published
# npm package (version follows the current DSH release; see the release
# branch/tag in the plugin repository).  The unstable wrapper lives in
# packages/dsh-api-balance-unstable.nix and builds from GitHub main instead.
#
# The npm tarball is pure JS with no install/build scripts.  Its only runtime
# dependency (@deepseek-ai/dsh-credentials) is resolved from the host dsh
# node_modules tree once the NixKits dsh module injects this package there.
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-api-balance";
  version = "0.3.0-rc.4.3";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://registry.npmjs.org/@kihara777/dsh-api-balance/-/dsh-api-balance-0.3.0-rc.4.3.tgz";
    hash = "sha256-r02ufuZkAHcTTZmRcsde1JG0Og1vUIxWm8c3juo14hY=";
  };

  # npm tarball extracts to package/.  No npm install: the tarball is
  # already the built package, and runtime dsh-* deps come from the host.
  sourceRoot = "package";
  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/node_modules/@kihara777/dsh-api-balance"
    cp -a . "$out/lib/node_modules/@kihara777/dsh-api-balance/"
    runHook postInstall
  '';

  meta = {
    description = "用量环 — DeepSeek Harness 的 API 用量余额插件（从 npm 锁定 0.3.0-rc.4.3）：用量圆环弹出面板显示余额、用量明细、图表与状态，并支持本地 Breeze 语音";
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
