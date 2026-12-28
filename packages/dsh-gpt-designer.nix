{
  lib,
  stdenv,
  fetchFromGitHub,
}:

# dsh-gpt-designer —— DSH 的 UI/UX 设计师插件「GPT 设计师」。
# 源码在独立仓库 https://github.com/Kihara777/dsh-gpt-designer；本包只做薄封装：
# 按 npm 布局装进 `$out/lib/node_modules/@kihara777/dsh-gpt-designer`。
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-gpt-designer";
  version = "1.0.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-gpt-designer";
    rev = "50801d5f8e8c9a5a498efd6f612a17bc90d65793";
    hash = "sha256-OF6GCKOBeO3aPjB++eZMIY0Bwb6vEJ7yw5VhP/ZuM5s=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    dest="$out/lib/node_modules/@kihara777/dsh-gpt-designer"
    mkdir -p "$dest"
    cp -r . "$dest"
    chmod -R u+w "$dest"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    pkgdir="$out/lib/node_modules/@kihara777/dsh-gpt-designer"
    for f in package.json cordis.patch.yml lib/index.js lib/register.js lib/config.js lib/openai-api.js lib/asset.js lib/consent.js lib/files.js lib/skill.js skills/gpt-designer/SKILL.md README.md; do
      [ -e "$pkgdir/$f" ] || { echo "产物缺件：$f" >&2; exit 1; }
    done
    echo "产物自检通过：GPT 设计师入口、工具、技能与文档齐备"
    runHook postInstallCheck
  '';

  meta = {
    description = "DSH plugin: GPT designer for UI/UX design via OpenAI API after user approval";
    homepage = "https://github.com/Kihara777/dsh-gpt-designer";
    license = {
      shortName = "MITNC-1.1";
      spdxId = "LicenseRef-MITNC-1.1";
      fullName = "MIT + No Capture License 1.1";
    };
    maintainers = [ ];
  };
})
