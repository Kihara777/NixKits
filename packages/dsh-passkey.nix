{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
}:

# 安全密钥（WebAuthn）设备绑定插件。
#
# **它只承载安全密钥这一件事** —— 绑定、查看、作废、断开。
# 不碰 `ds-harness-remote` 的 hello/connect/relay 那套协议：早期阶段
# 不把两个东西捆在一起（2026-11-28 她定的）。
#
# 与 dsh-api-balance 同一种形状：插件本体独立成仓，这里只做薄包装，
# 让 `nixkits.dsh` 模块能声明式安装（版本由 Nix 钉住、随系统世代回滚）。
#
# 升级时要同时改 `version`、`rev`、`hash` 与 `npmDepsHash`；
# 流程见 `nix-flake-update-check` 技能。
buildNpmPackage (finalAttrs: {
  pname = "dsh-passkey";
  version = "0.1.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Kihara777";
    repo = "dsh-passkey";
    rev = "9f3a4ea91e7cccb04cb22d08b4f593970ea49c83";
    hash = "sha256-kUKydc0DLxDxDhiq+jErP51YTxT6y+rlY/CgyJ3O7y0=";
  };

  # `@simplewebauthn/server` 需要联网装依赖；lock 文件已入库。
  npmDepsHash = "sha256-0832upHrblFbRrIXnPvhknSLUJ6qkzJnke767/gkXcM=";

  # 纯 JS 插件（index.js / client.js 已提交），没有构建脚本。
  dontNpmBuild = true;

  meta = {
    description = "Passkey (WebAuthn) 设备绑定插件 for the DeepSeek Harness — 用安全密钥把设备绑定到 DSH，并在宿主界面里管理已绑定的凭据";
    homepage = "https://github.com/Kihara777/dsh-passkey";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
})
