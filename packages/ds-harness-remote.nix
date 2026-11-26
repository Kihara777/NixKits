{
  lib,
  stdenv,
  fetchurl,
  version ? "0.6.8",
  hash ? "sha256-8lzYajbrsuzvZo80Wj1D1L4UiZHn8M5VS/RBwysmZOM=",
}:

# ds-harness-remote —— dsh 的 P2P 远程访问插件（Host 侧）。
#
# ## 它解决什么
#
# dsh-go（Android）要连一台跑着 dsh 的电脑。直连需要 NAT 穿透 + 端到端加密，
# 这个插件提供 Host 侧的那一半：把本机 dsh 登记到一个 Relay Server 上，
# 再由客户端经 Noise_IK_25519_ChaChaPoly_SHA256 与它建立加密通道。
#
# **Relay 只转发密文。** 这不是「信任服务器」的模型，是「服务器不需要被信任」的模型。
#
# ## 为什么在这里打包而不是 `dsh plugin add`
#
# 本仓的 dsh 走 `nixkits.dsh.plugins.packages`：包被注入 dsh 的 node_modules 树，
# 同时生成 cordis.patch.yml 的条目行。**用 nix 包意味着版本与构建产物可复现**，
# 而 `dsh plugin add` 拉的是 npm 最新版，下次 reboot 可能已经不是同一个东西。
#
# ## 服务地址**不在这里写死**
#
# 上游 `cordis.patch.yml` 的默认配置是 `serverUrl: https://dsh.r2049.cn`
# （第三方）。本仓在模块层用 `settings."ds-harness-remote".serverUrl` 覆盖它，
# 指向自建的 `https://dsh.g41.moe`。**打包不预置立场，配置才决定连哪。**
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-harness-remote";
  inherit version;

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://registry.npmjs.org/ds-harness-remote/-/ds-harness-remote-${finalAttrs.version}.tgz";
    inherit hash;
  };

  # **不用 `buildNpmPackage`**（2026-11-27）：它必然要 `npmDepsHash` 与一个
  # vendored lockfile，而本包**根本不需要自己的 node_modules**——
  # 它作为插件被注入 dsh 的树，peer 由 dsh 侧提供（`@deepseek-ai/cordis` 等）。
  #
  # 上游 tarball 里 `dist/` 已是构建产物（Host bundle、client bundle、locales），
  # 没有任何要跑的构建步骤。所以这就是一次**解包 + 摆放**。
  #
  # 代价说清楚：`optionalDependencies` 里的 `@roamhq/wrtc` 不进来，
  # 于是 **P2P 直连不工作，一律回落 Relay**。上游文档明写这是支持的回退路径
  # （「Clients automatically fall back to Relay」），而 Relay 本身就是端到端加密的。
  # 要开 P2P 就在 dsh 的 node_modules 里另注入 wrtc —— **别以为它现在能用。**
  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/node_modules/ds-harness-remote
    cp -r . $out/lib/node_modules/ds-harness-remote/
    runHook postInstall
  '';

  meta = {
    description = "P2P-based end-to-end encrypted remote access to DeepSeek Harness (Host plugin for dsh-go)";
    homepage = "https://github.com/liguobao/ds-harness-remote";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
})
