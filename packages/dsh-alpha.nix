# dsh-alpha — 最新预发布通道（追 npm next）
#
# ── 2026-12-28 复核：next 0.3.0-rc.5 → 0.4.0-rc.1 ────────────────────────
# dist-tags：{ "alpha": "0.4.0-alpha.3", "next": "0.4.0-rc.1", "latest": "0.4.0-rc.1" }。
# 本通道跟 next 升到 0.4.0-rc.1（alpha 线 0.4.0-alpha.3 未追）。
# vendored lock 按 2026-12-28 tarball 重新生成；npmDepsHash 从 fakeHash 构建的 got 回填；
# 插件清单（--dump-default-config）259 条（203.0-rc.5 为 232 条）——alpha 独有 66、stable 独有 9。
#
# Thin wrapper around the stable dsh.nix with version + hash + channel overrides.
#
# ── 2026-12-25 复核：next 0.3.0-rc.4 → 0.3.0-rc.5 ────────────────────────
# dist-tags：{ "alpha": "0.4.0-alpha.1", "next": "0.3.0-rc.5", "latest": "0.3.0-rc.4" }。
# 本通道跟 next 升到 0.3.0-rc.5（0.4.0-alpha.1 属另一条 0.4 预发布线，未追）。
# vendored lock 按 2026-12-25 tarball 重新生成（npm install --package-lock-only，
# 不带 --legacy-peer-deps）；npmDepsHash 从 lib.fakeHash 构建报错里的 got 回填；
# 插件清单（--dump-default-config）与 rc.4 逐字节相同 → 四语文档只改版本号。
#
# ── 为什么跟 npm `next`（2026-12-21 复核；上一次 2026-10-15 跟 `alpha`）────
# 三个 dist-tag 在 2026-12-21 的取值（`npm view @deepseek-ai/dsh dist-tags --json`）：
#
#     { "alpha": "0.3.0-alpha.1", "next": "0.3.0-rc.4", "latest": "0.3.0-rc.4" }
#
# **复核结论：`alpha` 已落后**（0.3.0-alpha.1 < 0.3.0-rc.4），故改跟 `next`。
# 判据仍是「哪个 tag 指到的版本更新」。这次升级同时带来一项具体收益：
# 0.3.0-rc.4 的 llm-pi-ai 依赖 ^1.9.0，重新生成 lock 后 pi-ai 到 **1.10.0**
# ——内置模型目录里才有 `gpt-6.3-astra`（旧的 pi-ai 1.6.0 目录只到 6.2-astra）。
#
# ── 历史（已被 2026-12-21 取代）：2026-10-08 改回跟 `alpha`；2026-10-15 复核 ──
# 当时 dist-tags `{ "alpha": "0.2.1-alpha.3", "next": "0.2.0-rc.2",
# "latest": "0.2.0-rc.2" }`，`alpha` 领先，故跟 `alpha`；更早 2026-10-02 跟 `next`
# 是因为 `alpha` 挂在 0.1.x 旧线上、比 stable 低。判据不变，取值会反转。
#
# 与 stable 的**行为差异有两处**：① dsh 版本（本通道更新），故 hash / npmDepsHash /
# vendored lock **各自独立**——版本不同时不能共用 stable 的 lock；② **预设内容**
# ——`dshChannel = "alpha"` 让 modules/dsh.nix 的预设跟仓库 HEAD，而 stable 用
# dsh-nixos-shell-stable 钉住的 commit（稳定通道的预设内容冻结）。
{ callPackage, lib, allowLanSettings ? false }:
callPackage ./dsh.nix {
  version = "0.4.0-rc.1";
  hash = "sha256-6vKCQWSFCb860oSUG/qASHYDzID2VGZPMXqMPRHq1s4=";
  npmDepsHash = "sha256-1tZSrRIexrJpq65wwik1NQ/Hb4haj+NqCNMHX5Ur6hk=";
  # 与 stable 版本不同 ⇒ 不同 tarball ⇒ 独立的 vendored lock。生成方式（AGENTS.md
  # 的 npm 流程）：tarball 的 package.json 经 dsh.nix postPatch **同一段** awk 去掉
  # devDependencies，再 `npm install --package-lock-only`（**不加** --legacy-peer-deps，
  # 否则 peer 条目缺失、构建报 ENOTCACHED）。成品须与 npm fixup 后的那份逐字节一致
  # ——可比对 `/nix/store/…-dsh-<version>-npm-deps/package-lock.json`。
  #
  # ⚠️ 2026-10-15 实测：上面这条 `npm install --package-lock-only` 路线**会产生一份
  # 与 npm fixup 不一致的 lock**（本次差异含 `zod` 4.6.7 vs fixup 的 4.6.6，共 9 处），
  # 构建报 `npmDepsHash is out of date`。原因是该命令按当前 registry 解析传递依赖，
  # 而 fixup 用的是 lock 里已钉住的那套。**判据只有 `cmp` 那条**——不要假设
  # 「按文档命令生成的 lock 就是对的」。可靠路线：置 `npmDepsHash = lib.fakeHash`
  # 构建一次（让 fixup 真实跑起来），再从报错里的 `got:` 取真值、并把
  # `/nix/store/…-dsh-<version>-npm-deps/package-lock.json` 直接复制成本文件。
  #
  # ⚠️ 更要紧：**同名 store 路径不等于同版本内容**。`npmDepsHash` 写错时，fixup 会
  # 按旧哈希命中**旧的** `…-dsh-<version>-npm-deps`（本次实测到名为 alpha.3、
  # 内容却是 alpha.2 的 lock，md5 与 alpha.2 的那份相同）。拿它做 `cmp` 会
  # 「证明」错的东西——比对前先确认该路径里的 `"version"` 就是本次升到的版本。
  lockFile = ./dsh-package-lock-alpha.json;
  dshChannel = "alpha";
  inherit allowLanSettings;
}
