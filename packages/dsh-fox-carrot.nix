{
  lib,
  stdenv,
  fetchFromGitHub,
}:

# dsh-fox-carrot —— DSH 插件「狐萝卜」：把目标挂成同会话 goal、交互式设最大轮数，
# 之后由 DSH 内建 goal 轮驱自动继续。源码在 https://github.com/Kihara777/dsh-fox-carrot。
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-fox-carrot";
  version = "1.0.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-fox-carrot";
    rev = "b77957ccbe7cf19257020c7e50e7c78637f684fd";
    hash = "sha256-VKZJY7bjRbH9o0HtKFiKfFQrDSqI2kaxCzN3LpidwE8=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    dest="$out/lib/node_modules/@kihara777/dsh-fox-carrot"
    mkdir -p "$dest"
    cp -r . "$dest"
    chmod -R u+w "$dest"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    pkgdir="$out/lib/node_modules/@kihara777/dsh-fox-carrot"
    for f in package.json cordis.patch.yml lib/index.js lib/register.js lib/skill.js skills/fox-carrot/SKILL.md README.md; do
      [ -e "$pkgdir/$f" ] || { echo "产物缺件：$f" >&2; exit 1; }
    done
    echo "产物自检通过：狐萝卜入口、工具、技能与文档齐备"
    runHook postInstallCheck
  '';

  meta = {
    description = "DSH plugin: 狐萝卜 (fox carrot) — hang a goal with interactive max-rounds question and auto-continue";
    homepage = "https://github.com/Kihara777/dsh-fox-carrot";
    license = {
      shortName = "MITNC-1.1";
      spdxId = "LicenseRef-MITNC-1.1";
      fullName = "MIT + No Capture License 1.1";
    };
    maintainers = [ ];
  };
})
