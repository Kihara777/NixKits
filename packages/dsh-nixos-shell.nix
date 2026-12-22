{
  lib,
  # 构建期派生预设树要用 runCommand（见 presetsDerived），所以显式接 pkgs。
  pkgs,
  buildNpmPackage,
  # 预设内容来源：一个含 `<mode>/preset.patch.yml` + `<mode>/skills/` 的目录。
  #
  # 默认 = 仓库内目录（HEAD）。stable 通道传**钉住 rev** 的那一份，见
  # dsh-nixos-shell-stable.nix —— 稳定通道的预设内容要冻结，不能随 HEAD 漂。
  #
  # 为什么是包参数而不是在 flake 层拼 store 路径：`presets/` 是预设正文、各预设
  # 自带技能目录、构建期生成的 skills-nixos 三个东西的**同一棵树**。modules/dsh.nix
  # 从它读 preset.patch.yml 正文，skill-filesystem 行运行期又从这个包解析技能根
  # ——参数化保证「读到哪份正文」与「技能来自哪棵树」永远是同一份。
  presetsSource ? ./dsh-nixos-shell/presets,
}:

let
  # ── 预设树：成品在构建期由「父 + 差异」生成（2026-11-09）──────────────
  #
  # 每个带 `overlay.yml` 的预设目录只维护差异，成品在这里生成。**成品不进 git**：
  # 同一段内容有两个来源就一定会漂，而 2026-11-09 那天的一份 916 行拷贝让
  # 「改上游」变成了「改一份没人用的代码」。
  #
  # 用 runCommand 而不是 IFD：`modules/dsh.nix` 靠 `builtins.readFile` 在**求值期**
  # 读这张树，IFD 会让纯求值失效。派生树本身就是 store 路径，读它没有副作用。
  presetsDerived = pkgs.runCommand "dsh-nixos-shell-presets" {
    nativeBuildInputs = [ (pkgs.python3.withPackages (ps: [ ps.pyyaml ])) ];
  } ''
    cp -r ${presetsSource} $out
    chmod -R u+w $out
    for layer in "$out"/*/overlay.yml; do
      [ -f "$layer" ] || continue
      dir=$(dirname "$layer")
      python3 ${../lib/apply-overlay.py} "$out/nixos-mode/preset.patch.yml" "$layer" > "$dir/preset.patch.yml"
    done
  '';

  # Skills registered by the NixOS模式 preset (and inherited by 维护模式).
  # Sourced from the repo `skills/` tree at build time; keep in sync with the
  # `customSkillDirs` entry that points at `skills-nixos/`.
  nixosModeSkills = [
    "nixos-modern-cli"
    "recover-nixos-config"
    "nixos-specialisation-tuning"
    # 磁盘/垃圾清理（交互式多选 + dey-run 只读预演）；随 nixos-mode 的
    # skills-nixos/ 一同带入 NixOS模式、维护模式与狐莉模式（派生预设共用该根）。
    "nixos-garbage-cleanup"
    # 六个自我维护机制（日记闸门 / 开局对账 / 事实核查 / 自我观察 / 自检收据 / 长任务结局）。
    # 它讲的是「agent 怎么不让自己的记忆烂掉」，与 NixOS 无关，但 NixOS 模式同样是
    # 长期会话——2026-10-21 决定加：此前只有维护模式与逆向模式有它。
    "agent-self-maintenance"
  ];
  # The subset must live INSIDE each preset directory: the NixOS module seeds a
  # preset with `cp -r presets/<mode> $DSH_HOME/.agent-presets/<id>`, so a root
  # pointing outside the preset directory (`../../skills-nixos/`) still resolves
  # in the store but dangles once seeded — the copy does not carry it along.
  # `skills-nixos/` therefore sits beside the preset's own `skills/`, which is
  # what the existing root already relies on.
  presetDirs = [
    "presets/nixos-mode"
    "presets/maintenance-mode"
  ];
in
buildNpmPackage (finalAttrs: {
  pname = "dsh-nixos-shell";
  version = "0.1.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = ./dsh-nixos-shell;

  # Embed the repository's canonical skills/ tree so the maintenance-skills
  # preset entry (维护模式) can register the latest skill content as runtime
  # skills at apply time — the repo skills/ directory stays the single source
  # of truth, the package snapshots it at build time.
  #
  # `presets/*/skills-nixos/` is a whitelisted subset of the same tree,
  # registered by the NixOS模式 preset (and therefore by 维护模式, which derives
  # from it). A subset directory is needed because the skill-filesystem
  # provider registers every child of each configured root — pointing it at the
  # whole `skills-embedded/` tree would also mount the documentation/maintenance
  # skills, which belong to 维护模式 only. Generating it at build time keeps the
  # repo tree the single source of truth: no committed duplicate to drift.
  postPatch = ''
    # 预设树换成 presetsSource 指定的那份。默认就是 src 里那份（自复制，无害）；
    # stable 变体给的是钉住 rev 的 packages/dsh-nixos-shell/presets。
    #
    # 用 rm -rf + cp -r 整体替换，而不是逐文件覆盖：两个 rev 的预设**集合**可能
    # 不同（增删过预设目录），逐文件覆盖会把 HEAD 独有的旧目录留在树里。
    rm -rf ./presets
    cp -r ${presetsDerived} ./presets
    # store 里的源树是只读的（0555 目录），而下面要往每个预设目录里建
    # skills-nixos/ —— 先放开写权限，否则 mkdir 直接 Permission denied。
    chmod -R u+w ./presets

    cp -r ${../skills} ./skills-embedded
    for preset in ${lib.concatStringsSep " " presetDirs}; do
      mkdir -p "$preset/skills-nixos"
      for skill in ${lib.concatStringsSep " " nixosModeSkills}; do
        cp -r "${../skills}/$skill" "$preset/skills-nixos/$skill"
      done
    done
    chmod -R u+w ./skills-embedded ./presets
  '';

  # modules/dsh.nix 从 `passthru.presetsSource` 在**求值期**读 preset.patch.yml
  # 正文（stable 变体给的是 builtins.fetchTarball 取到的路径，故没有
  # import-from-derivation）。少了它，模块会明确报错而不是猜路径。
  passthru = { presetsSource = presetsDerived; };

  # dsh ecosystem packages declare peers against same-release prereleases;
  # the plugin resolves those peers from the host dsh tree at runtime.
  # Lock generation and install both need the legacy resolver.
  npmFlags = [ "--legacy-peer-deps" ];

  # Pure JS plugin (lib/index.js committed); no build script to run.
  dontNpmBuild = true;

  # Same dependency tree as the former dsh-nix-shell package (dsh-tools +
  # schemastery, peers resolved at runtime from the host dsh tree).
  npmDepsHash = "sha256-5jd5O4OKcpd7aL02e8J5uZhgY8Ju2JO0BGNOqj3lte8=";

  meta = {
    description = "Consolidated NixOS operations plugin for the DeepSeek Harness (shell execution, tool bootstrap, sudo daemon routing, read-only NixOS diagnostics, NixOS-mode gate and maintenance-mode skill presets)";
    homepage = "https://github.com/Kihara777/NixKits";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
})
