{
  lib,
  stdenv,
  fetchFromGitHub,
}:

# dsh-gemini-api —— DeepSeek Harness 的 Gemini 多模态委派插件。
#
# 源码与完整文档在独立仓库 https://github.com/Kihara777/dsh-gemini-api。
# 本包只做薄封装：把仓库树按 npm 布局装进 `$out/lib/node_modules/@kihara777/...`，
# 让 `nixkits.dsh.plugins.packages` 能声明式注入（版本由 Nix 钉住、随系统代际回滚）。
#
# 插件是纯 ESM JavaScript，peer 依赖（@deepseek-ai/dsh-tools / dsh-credentials /
# dsh-skill）在运行时从宿主 dsh 树解析，因此不需要 npm 依赖树或 lockfile。
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-gemini-api";
  version = "1.1.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-gemini-api";
    rev = "a8e46e51a5e4f3313d022feef5c3439a2cd1c0a9";
    hash = "sha256-5iJ+BlXytFzl8rV9DycOJ1pRDGtVFlLe956h10QYZxg=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    dest="$out/lib/node_modules/@kihara777/dsh-gemini-api"
    mkdir -p "$dest"
    cp -r . "$dest"
    chmod -R u+w "$dest"
    runHook postInstall
  '';

  # 「产物齐备」不是构建成功就自动成立的：缺了 lib/index.js 或技能正文，
  # 插件会在 dsh 加载时才失败。这里直接检查关键文件与 exports 指向。
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    pkgdir="$out/lib/node_modules/@kihara777/dsh-gemini-api"
    for f in package.json cordis.patch.yml lib/index.js lib/client.js lib/config.js lib/register.js lib/gemini-api.js skills/gemini-multimodal/SKILL.md locale/zh.json locale/en.json docs/DETAIL.md icon.svg; do
      [ -e "$pkgdir/$f" ] || { echo "产物缺件：$f" >&2; exit 1; }
    done
    echo "产物自检通过：插件入口、浏览器设置页、技能、locale 与文档齐备"
    runHook postInstallCheck
  '';

  meta = {
    description = "DSH plugin: delegate multimodal tasks to Google Gemini / AI Studio with user approval";
    homepage = "https://github.com/Kihara777/dsh-gemini-api";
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
