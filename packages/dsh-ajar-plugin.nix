{
  lib,
  stdenv,
  fetchFromGitHub,
}:

# ajar 的面板入口 —— dsh 侧栏那个按钮 + 面板（挂在 dsh 自己的 `/api/ajar/` 上）。
#
# **它带着 hatch 的 `src/` 一起装**，因为面板要读的东西（主机密钥、名单、发码）
# 全在那里：`hostkey.js` 与 `pairing.js`。复刻一份是分叉 —— 而分叉的第一个编辑者
# 就会让两边不一样。
#
# `@kihara777/dsh-ajar-seam` 在 hatch 仓里是 `file:` 依赖，Nix 沙箱里那样的路径
# 不存在，所以这里直接把 seam 的 `src` 取下来摆成 `node_modules` 里的包
# （和 `~/dsh-ajar-lodge/flake.nix` 里的 installer 同一个做法）。
stdenv.mkDerivation (finalAttrs: {
  pname = "dsh-ajar-plugin";
  version = "0.1.0";

  strictDeps = true;
  __structuredAttrs = true;

  seamSrc = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-ajar-seam";
    rev = "b1a660464420f0a5cee1bd2c9bb828b8fb67331b";
    # 用假哈希逼出来的树哈希（`fetchFromGitHub` 要的是解包后那棵树，
    # 不是 tarball 文件 —— 两者不同，实测踩过）。
    hash = "sha256-Eq7wLB4sRHZW9BBxAm9eHoSteNPeigyfW1vWf3fKYXY=";
  };

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-ajar-hatch";
    rev = "72c62148a8cde3e215fc5f214b911a65895e8174";
    hash = "sha256-CpVkR+xW+v7vyGC1SmC0TROk/XDvJrrkfHrhSXNhr0Q=";
  };

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    # **必须是 npm 的布局**（`$out/lib/node_modules/<name>`）——
    # dsh 那个 with-plugins 的打包按这个路径去 tar 插件的 `lib/node_modules`。
    # 我第一次把文件摆在 $out 根，build 直接报
    #   tar: …-dsh-ajar-plugin-0.1.0/lib/node_modules: Cannot open
    dest=$out/lib/node_modules/@kihara777/dsh-ajar-plugin
    mkdir -p $dest/node_modules/@kihara777/dsh-ajar-seam
    # 面板入口（package.json 的 main / exports 都在这一层）
    cp -r ./plugin/. $dest/
    # 它 import 的是 `../src/…` —— 所以 src 必须与入口同级
    cp -r ./src $dest/src
    # file: 依赖在沙箱里不存在，直接把 seam 的 src 摆成包
    cp -r ${finalAttrs.seamSrc}/src/. $dest/node_modules/@kihara777/dsh-ajar-seam/
    # **开发时入口在 `plugin/`，所以源码里写的是 `../src/…`；装出来入口在根，
    # 那一层就出界了** —— 实测：`ERR_MODULE_NOT_FOUND file:///nix/store/src/hostkey.js`。
    # 只改这一层，不改开发时的形状（那边 `plugin/` 与 `src/` 是兄弟）。
    substituteInPlace $dest/index.js --replace-fail "'../src/" "'./src/"
    runHook postInstall
  '';

  meta = {
    description = "ajar 的面板入口：dsh 侧栏那个按钮 + 面板（走 dsh 自己的 API）";
    homepage = "https://github.com/Kihara777/dsh-ajar-hatch";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
})
