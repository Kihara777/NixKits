{
  lib,
  stdenv,
  fetchFromGitHub,
}:

# dsh-linghu —— DSH 插件「玲狐」：通过共享的 linghud 服务控制口袋玲珑（Linglong Host）。
# 与 linghu-qt 页面一一对应的三类工具（信息 / 配置 / 测试）、玲狐小姐本地助手、
# 玲珑检测与远程连接（unix socket / tcp / ssh 隧道）、内嵌技能。
# 源在 https://github.com/Kihara777/msfox-linghu 的 dsh-plugin/ 子目录；与 qt 应用同版本、同步发布。
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-linghu";
  version = "0.1.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "msfox-linghu";
    rev = "6050e571f336fbe1158b4c9bb321400a133e92c2";
    hash = "sha256-vrm9kJoTVP/IHKrWYJ+FsHozA+u23unXMAAF8qJdBXg=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    # 必须按 npm 布局摆（$out/lib/node_modules/<name>）——dsh 的 with-plugins 打包按这个路径 tar 插件。
    dest="$out/lib/node_modules/@kihara777/dsh-linghu"
    mkdir -p "$dest"
    cp -r dsh-plugin/. "$dest/"
    chmod -R u+w "$dest"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    pkgdir="$out/lib/node_modules/@kihara777/dsh-linghu"
    for f in package.json cordis.patch.yml index.js docs/DETAIL.md locale/en.json locale/zh.json icon.svg skills/linghu/SKILL.md; do
      [ -e "$pkgdir/$f" ] || { echo "产物缺件：$f" >&2; exit 1; }
    done
    grep -q '"name": "@kihara777/dsh-linghu"' "$pkgdir/package.json" || { echo "package.json name 不匹配" >&2; exit 1; }
    echo "产物自检通过：dsh-linghu 工具、内嵌技能与文档齐备"
    runHook postInstallCheck
  '';

  meta = {
    description = "DSH plugin: 玲狐 (Linghu) — control a Linglong Host through the shared linghud service (info/config/test tools, remote connections, bundled skill)";
    homepage = "https://github.com/Kihara777/msfox-linghu";
    license = {
      shortName = "MITNC-1.1";
      spdxId = "LicenseRef-MITNC-1.1";
      fullName = "MIT + No Capture License 1.1";
    };
    maintainers = [ ];
  };
})
