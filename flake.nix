{
  description = "NixKits - A comprehensive NixOS flake repository";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
  } @ inputs:
  let
    allSystems = flake-utils.lib.defaultSystems ++ [ "riscv64-linux" ];
  in flake-utils.lib.eachSystem allSystems (system: let
    pkgs = nixpkgs.legacyPackages.${system};
    # godot-ai 需要这两个 overlay **同时**链上：fastmcp/fastmcp-slim 要 4.0.5，
    # 其余运行时包要与 v4 fail-closed 校验表逐项相等（4.2.3 共 14 项）。
    # 两者缺一，`godot-ai --version` 都会崩在启动校验上。
    # ⚠️ 这里与 overlays/default.nix 是**两个落点**，必须同步——只改一处时构建产物
    # 仍用旧依赖：构建通过，运行即死（历史事故）。
    # 两文件都经 nixpkgs 的 `pythonPackagesExtensions` 挂载（可叠加），故与先后顺序无关。
    godotPkgs = (pkgs.extend self.overlays.fastmcp).extend self.overlays.godot-ai-v4-deps;
    kitsfmtDrv = pkgs.callPackage ./packages/kitsfmt.nix { };
  in {
    packages = rec {
      # Breeze-TTS-2.cpp（2026-11-27）：本地语音合成的运行时。
      # 打的是官方 release 的 linux-x64-vulkan 预编译件——从源码编要拉整套
      # Vulkan SDK，而产物依赖实测只有 libvulkan.so.1 一条（见包内注释）。
      # **模型不在这里**：3.4 GB 的 GGUF 是独立的 `breeze-tts-model` 派生，
      # 因为它不随二进制版本走，塞进同一个闭包等于每次换代多背一份。
      # dsh-go 的 Host 侧插件（2026-11-27）：把本机 dsh 登记到 Relay Server，
      # 由客户端经 Noise 加密通道连接。**它不是一个「远程桌面」，是一条加密隧道。**
      ds-harness-remote    = pkgs.callPackage ./packages/ds-harness-remote.nix { };
      breeze-tts           = pkgs.callPackage ./packages/breeze-tts.nix { };
      breeze-tts-model     = pkgs.callPackage ./packages/breeze-tts-model.nix { };
      blender-mcp          = pkgs.callPackage ./packages/blender-mcp.nix { };
      codewhale            =
        if pkgs.stdenv.hostPlatform.isRiscV
        then pkgs.callPackage ./packages/codewhale-src.nix { }
        else pkgs.callPackage ./packages/codewhale.nix { };
      kitsfmt              = kitsfmtDrv;
      opencode-telegram    = pkgs.callPackage ./packages/opencode-telegram.nix { };
      # 上游 nixpkgs 已收录（2026-08-29 加入，2026-10-13 到 2.6.0），只保留同名别名
      mcp-searxng          = pkgs.mcp-searxng;
      # 上游 nixpkgs 已收录（PR #574725，2026-10-19 合并），只保留同名别名
      obs-bilibili-stream  = pkgs.obs-studio-plugins.obs-bilibili-stream;
      # REA（Reverse Engineer Anything）：npm 包 rea-agents 的 Nix 封装。
      # 平台只声明 x86_64/aarch64-linux —— @lydell/node-pty 只发这两个架构的
      # 预编译件，riscv64 上会缺 node-pty（不是「没测过」，是「不支持」）。
      rea                  = pkgs.callPackage ./packages/rea.nix { };
      ruyi                 = pkgs.callPackage ./packages/ruyi/ruyi.nix { };
      ruyi-beta            = pkgs.callPackage ./packages/ruyi/ruyi-beta.nix { };
      ruyi-alpha           = pkgs.callPackage ./packages/ruyi/ruyi-alpha.nix { };
      godot-ai             = godotPkgs.callPackage ./packages/godot-ai.nix { };
      # 掌灯模式的 B 站能力（2026-11-04 加）。`bili-agent` 钉死
      # `bilibili-api-python==17.4.2`，而 nixpkgs 没有那个包——所以自带一个，
      # 并在下面显式传进去（`packages` 是 `rec`，兄弟属性可直接引用）。
      bilibili-api-python  = pkgs.callPackage ./packages/bilibili-api-python.nix { };
      bili-agent           = pkgs.callPackage ./packages/bili-agent.nix {
        inherit bilibili-api-python;
      };
      # 素材库 → AI 出片（TTS + Remotion）→ 审核发布的完整插件（2026-11-04 加）。
      # Chromium 打进了它的闭包——Remotion 要有 Chromium 内核，而它的探测只认
      # Windows 路径，所以包内 `postPatch` 把默认浏览器钉到闭包里那个。
      dsh-bili-workbench   = pkgs.callPackage ./packages/dsh-bili-workbench.nix { };
      # XDNA NPU 的用户态（XRT）——2026-11-04 加。内核那半由内核自带
      # （`amdxdna` 0.10.0），这里只有运行时。版本钉死 `amd/xdna-driver` 的
      # submodule 指的 commit，不用 XRT master。
      xrt                  = pkgs.callPackage ./packages/xrt.nix { };
      # XRT 与 NPU 之间的那层胶水（2026-11-04 加）。XRT 基座认的是 PCIe 板卡，
      # 装上它之后 `xrt-smi` 仍是 `0 devices`；这个 shim 才是让 amdxdna 设备
      # 出现在 XRT 里的那一步。内核模块由内核自带，本包只有用户态。
      xdna-xrt-plugin      = pkgs.callPackage ./packages/xdna-xrt-plugin.nix {
        inherit xrt;
      };
      dsh                  = pkgs.callPackage ./packages/dsh.nix { };
      dsh-alpha            = pkgs.callPackage ./packages/dsh-alpha.nix { };
      dsh-nixos-shell      = pkgs.callPackage ./packages/dsh-nixos-shell.nix { };
      # 同上，但预设内容**冻结**在 dsh-nixos-shell-stable.nix 钉住的 rev
      # （stable 通道用；默认变体跟仓库 HEAD）。modules/dsh.nix 按 dsh 通道自动
      # 二选一，不需要用户手写。
      dsh-nixos-shell-stable = pkgs.callPackage ./packages/dsh-nixos-shell-stable.nix { };
      dsh-api-balance      = pkgs.callPackage ./packages/dsh-api-balance.nix { };
      dsh-api-balance-unstable = pkgs.callPackage ./packages/dsh-api-balance-unstable.nix { };
      dsh-gemini-api       = pkgs.callPackage ./packages/dsh-gemini-api.nix { };
      dsh-gpt-designer     = pkgs.callPackage ./packages/dsh-gpt-designer.nix { };
      dsh-fox-carrot       = pkgs.callPackage ./packages/dsh-fox-carrot.nix { };
      dsh-linghu           = pkgs.callPackage ./packages/dsh-linghu.nix { };
      dsh-ajar-plugin     = pkgs.callPackage ./packages/dsh-ajar-plugin.nix { };
      dsh-webauthn-host    = pkgs.callPackage ./packages/dsh-webauthn-host.nix { };
      # 独立分发的 Agent 预设包（新闻三要素模式）：只装预设数据，模块把它
      # 注册为 agent-presets roster 的额外 root。
      dsh-preset-news-three-elements = pkgs.callPackage ./packages/dsh-preset-news-three-elements.nix { };
    };

    # 仓库自检集合，全部挂入 `nix flake check`（CI 每次 push 执行）：
    # - preset-derivation：维护模式必须完整派生自 NixOS模式
    # - preset-bundle：包内技能快照必须与 skills/ 树逐字节一致
    # - workflow-coverage：每个包都有构建 workflow（例外显式登记）
    # - doc-links：文档相对链接可达、语言切换器四语齐全
    # - skill-registry：skills/ 下每个技能都必须被某个注入器认领
    # - doc-versions：文档版本号与包定义一致（四语 + 通道表）
    # - doc-counts：文档里能从源机械读出的计数与源一致（词典条数、自检项数）
    # - maintenance-log：四语条目数一致、时间戳精确、SHA 去重、pcn 无假名
    # - session-sources：预设插件写进会话的消息来源不得用 v3 旧形状（kind: "plugin"）
    # - self-tests：每个自检都必须能被「已知的坏输入」撞响（对照 + 注入 + 断言红得对）
    # - news-mode-tests：新闻三要素模式插件的行为测试
    # - maintenance-skills-tests：维护技能注入在目录不可读/缺 SKILL.md 时必须抛错
    # - module-eval：每个 nixosModules.* 都要能在最小配置下求值到 toplevel drvPath
    checks = {
      preset-derivation = pkgs.runCommand "check-preset-derivation" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-preset-derivation.py
        touch $out
      '';

      preset-bundle = pkgs.runCommand "check-preset-bundle" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-preset-bundle.py
        touch $out
      '';

      workflow-coverage = pkgs.runCommand "check-workflow-coverage" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-workflows.py
        touch $out
      '';

      doc-links = pkgs.runCommand "check-doc-links" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-doc-links.py
        touch $out
      '';

      doc-versions = pkgs.runCommand "check-doc-versions" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-doc-versions.py
        touch $out
      '';

      # skills/ 下每个技能必须有归属（被某个注入器登记、translate-* 自动发现、
      # 或写进检查器的 NOT_INJECTED 并说明理由）。补这条是因为 2026-10-12 发现
      # 两个 package-upstream 技能在 skills/ 里躺了两天而从没被注册过。
      skill-registry = pkgs.runCommand "check-skill-registry" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-skill-registry.py
        touch $out
      '';

      doc-counts = pkgs.runCommand "check-doc-counts" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-doc-counts.py
        touch $out
      '';

      maintenance-log = pkgs.runCommand "check-maintenance-log" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-maintenance-log.py
        touch $out
      '';

      # 预设插件写进会话的消息来源不许用 v3 的旧形状（`kind: "plugin"`）：
      # dsh 0.2.0 的 v4 准入只拒这一个字面量，症状是整个 session「本机运行失败」。
      # 2026-10-03 实测：掌灯模式开局对账每开一个新会话就崩一次。
      session-sources = pkgs.runCommand "check-session-sources" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        cd ${self.outPath}
        python3 develop/check-session-sources.py
        touch $out
      '';

      # 每个自检都必须能被「已知的坏输入」撞响（对照 + 注入 + 断言红得对）：
      # 判据静默失灵过一次就不会自己说话——2026-10-05 一天里出现过三次。
      self-tests = pkgs.runCommand "check-self-tests" {
        nativeBuildInputs = [ pkgs.python3 pkgs.nodejs ];
      } ''
        cd ${self.outPath}
        python3 develop/check-selftests.py
        touch $out
      '';

      news-mode-tests = pkgs.runCommand "check-news-mode-tests" {
        nativeBuildInputs = [ pkgs.nodejs ];
      } ''
        node ${./packages/dsh-preset-news-three-elements}/tests/mode.test.mjs
        touch $out
      '';

      # maintenance-skills 插件的行为测试：技能目录读不到、或缺 SKILL.md 时
      # **必须抛错**，不能静默降级成「维护模式正常、只是技能不在」。
      # 2026-10-22 起（外部审计第 5 条）。测试用 options.root 注入坏输入，
      # 因此不依赖构建期生成的 skills-embedded/。
      maintenance-skills-tests = pkgs.runCommand "check-maintenance-skills" {
        nativeBuildInputs = [ pkgs.nodejs ];
      } ''
        # 整个包目录进 store：测试用相对 import（../lib/maintenance-skills.js），
        # 只投单个 .mjs 文件会让它解析到 store 根下的 /nix/lib（不存在）。
        node ${./packages/dsh-nixos-shell}/tests/maintenance-skills.test.mjs
        node ${./packages/dsh-nixos-shell}/tests/tool-skills.test.mjs
        node ${./packages/dsh-nixos-shell}/tests/apply-resume.test.mjs
        touch $out
      '';

      # ── 模块求值检查（外部审计第 4 条，2026-10-22）─────────────────────────
      # `nix flake check` 原本从不 eval `nixosModules.*`：obs 模块引用 nixpkgs
      # 尚不存在的 `obs-studio-plugins.obs-bilibili-stream` 时仓库全绿，直到
      # 某台机器 `nixos apply` 才炸（2026-10-21 实测两次）。
      #
      # 每个模块都用一份**最小可用配置** enable 后求值到 toplevel drvPath（不构建）。
      # 新增模块必须同时在这里加 fixture——`uncovered` 会拦下漏登记，
      # 所以「模块没被测到」不会是静默的。
      module-eval = let
        lib' = nixpkgs.lib;
        base = {
          system.stateVersion = "26.11";
          boot.loader.grub.enable = false;
          fileSystems."/".device = "/dev/null";
          fileSystems."/".fsType = "ext4";
          nixpkgs.overlays = [ self.overlays.default ];
        };
        fixtures = {
          ruyi = { nixkits.ruyi.enable = true; };
          rcc-fix = { nixkits.rcc-fix.enable = true; };
          asusd-pd-profile = { nixkits.asusd-pd-profile.enable = true; };
          asusd-thermal-guard = { nixkits.asusd-thermal-guard.enable = true; };
          opencode-telegram = { nixkits.opencode-telegram.enable = true; };
          obs-bilibili-stream = { nixkits.obs-bilibili-stream.enable = true; };
          dsh = { nixkits.dsh.enable = true; };
          # **fixture 要满足模块声明的前提**：它断言
          # `breeze.webUi.exposePort` 需要 lighttpd，而 module-eval 的
          # base 配置里没有 —— 于是整条 checks 红了。
          # 「最小可行配置」包含模块自己要求的东西。
          dsh-voice = {
            services.dsh-voice.enable = true;
            services.lighttpd.enable = true;
            # 它带的 TTS 模型是 unfree 的。**在 fixture 里显式允许** ——
            # 那是一条真实的部署前提，而不是「为了让它通过」的让步：
            # 任何人开这个服务都得做这件事。
            nixpkgs.config.allowUnfreePredicate = pkg:
              builtins.elem (lib'.getName pkg) [ "breeze-tts-model-q8_0" ];
          };
          shell-index = { nixkits.shellIndex.enable = true; };
        };
        # 无法在本仓 env 里求值的模块，**必须在这里登记理由**（不许静默跳过）。
        # 理由要具体到「缺哪一样东西」，不是「不好测」。
        uncoveredAllowed = {
          comfyui = ''
            它扩展的是 `services.comfyui`，而那一整套选项（enable / listen /
            environment / gpuSupport …）由外部 flake `comfyui-nix` 提供，本仓
            的 checks 不引入该依赖。要覆盖它，需要在下游（引入了 comfyui-nix 的
            仓库）里求值，或给本仓 checks 加一条可选 input。
          '';
        };
        evalOne = name: extra:
          (lib'.nixosSystem {
            inherit system;
            modules = [ base (self.nixosModules.${name}) ]
              ++ (if builtins.isList extra then extra else [ extra ]);
          }).config.system.build.toplevel.drvPath;
        results = lib'.mapAttrs (n: v: builtins.tryEval (evalOne n v)) fixtures;
        failures = lib'.filterAttrs (n: _: !results.${n}.success) fixtures;
        uncovered = builtins.filter
          (n: !(builtins.hasAttr n fixtures) && !(builtins.hasAttr n uncoveredAllowed))
          (builtins.attrNames self.nixosModules);
      in
        if failures != { } then
          throw ("module-eval: 这些模块在最小配置下求值失败："
            + lib'.concatStringsSep ", " (builtins.attrNames failures))
        else if uncovered != [ ] then
          throw ("module-eval: 这些 nixosModules 没有 fixture（新增模块请在 flake.nix 的 fixtures 里登记）："
            + lib'.concatStringsSep ", " uncovered)
        else
          # 用 `pkgs.runCommand "check-…"` 形态：`develop/check-doc-counts.py`
          # 靠这个形态数 checks 条目（2026-10-22 发现它只认这一种写法，
          # 先写成 writeText 时整项检查被静默漏计数——判据的射程比实际窄）。
          pkgs.runCommand "check-module-eval" { } ''
            echo "module-eval: ${toString (builtins.length (builtins.attrNames fixtures))} 个模块都能在最小配置下求值"
            touch $out
          '';
    };

    formatter = pkgs.writeShellScriptBin "kitsfmt-fmt" ''
      exec ${kitsfmtDrv}/bin/kitsfmt -i "$@"
    '';

    devShells = let
      inherit (self.packages.${system}) blender-mcp mcp-searxng opencode-telegram ruyi ruyi-beta ruyi-alpha godot-ai;
    in {
      opencode   = pkgs.callPackage ./develop/opencode.nix   { inherit blender-mcp mcp-searxng opencode-telegram godot-ai; };
      ruyi       = pkgs.callPackage ./develop/ruyi.nix       { inherit ruyi; };
      ruyi-beta  = pkgs.callPackage ./develop/ruyi-beta.nix  { inherit ruyi-beta; };
      ruyi-alpha = pkgs.callPackage ./develop/ruyi-alpha.nix { inherit ruyi-alpha; };
    };
  }) // {

    nixosModules.obs-bilibili-stream   = import ./modules/obs-bilibili-stream.nix;
    nixosModules.opencode-telegram     = import ./modules/opencode-telegram.nix;
    nixosModules.comfyui               = import ./modules/comfyui.nix;
    nixosModules.dsh                   = import ./modules/dsh.nix;
    nixosModules.dsh-voice             = import ./modules/dsh-voice.nix;
    nixosModules.shell-index           = import ./modules/shell-index.nix;
    nixosModules.rcc-fix = import ./modules/rcc-fix.nix;
    nixosModules.asusd-pd-profile = import ./modules/asusd-pd-profile.nix;
    nixosModules.asusd-thermal-guard = import ./modules/asusd-thermal-guard.nix;
    nixosModules.ruyi                 = import ./modules/ruyi.nix;

    overlays = {
      default           = import ./overlays/default.nix;
      efl-cross-fix     = import ./overlays/efl-cross-fix.nix;
      rcc-fix           = import ./overlays/rcc-fix.nix;
      "codewhale-sudo-fix" = import ./overlays/codewhale-sudo-fix.nix;
      breeze-black       = import ./overlays/breeze-black.nix;
      fastmcp            = import ./overlays/fastmcp.nix;
      godot-ai-v4-deps   = import ./overlays/godot-ai-v4-deps.nix;
    };

  };

  # Cachix binary cache configuration.
  # Placed at flake top level (not inside `outputs`) to avoid
  # `nix flake check` warning about unknown flake output.
  nixConfig = {
    extra-substituters = [ "https://nixkits.cachix.org" ];
    extra-trusted-public-keys = [ "nixkits.cachix.org-1:ycmoZnAnvjGsSzIMdGNmFdc65LeRW/GZ7GdN7KkRL8c=" ];
  };
}
