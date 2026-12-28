# dsh-voice —— 语音播报（2026-11-15）
#
# 两个出口共用一份声音能力：
#   Web UI    api-balance 插件 → /api/api-balance/speech → 直接调 Breeze
#   Telegram  Kitsunome/develop 里自己的 TTS 模块 → 也调 Breeze
#
# **没有中间层**（她 2026-11-15 定）：原先设计过一层 voice-gateway，她否掉了，
# 理由是「telegram 部分也是身体的隐私部分，和 telegram 功能打在一个包里，
# 不在 dsh-api-balance 中」。所以两边各自调 Breeze。
#
# **都不需要包 WAV 头**（2026-11-15 实测定的）：走 OpenAI 兼容路径要 `mp3`，
# 帧格式自带边界，流式也正确。wav 那条路的头部长度在流式时填不对
# （Breeze 用了 chunked 把传输层做对了，但 WAV 的文件层长度没法填），
# 所以「两份 pcmToWav」这个问题**从根本上不存在了**，不是靠约定去同步它。
#
# ## 为什么参考素材不进插件
#
# 她 2026-11-15 的原话：「breeze-tts 的参考语音和参考文本我们不再插件内提供
# （这是你身体的私密部分），提供插件设置选项和声明式配置即可」。
#
# 所以：**音频路径和文稿路径只在本文件**，Breeze 启动时读盘注册音色。
# 之后两边都只用 `voice_id`，参考素材不经过任何请求。
# 配置里只出现**路径**，那句话本身不出现（不入 `/etc/nixos` 的 git 历史）。
#
# ## 两个端口，别混
#
#    8605  Breeze 本体（只本机）        ← 插件与 Telegram 都连它
#    8625  lighttpd 反代（对外）        ← 手机走这个，已有，本模块不动
{ config, lib, pkgs, ... }:

let
  cfg = config.services.dsh-voice;

  # 用户级路径：今天 sudo 二进制的 setuid 位丢了（store 只读改不了），
  # 装系统服务要 rebuild，而她当时在休息。用用户目录 + systemd --user 绕开 root。
  # **这不是设计偏好，是当时的约束。** 等 sudo 修好后可以改回 /var/lib。
  home = "/home/kix";
  dataDir = "${home}/.local/share/breeze-tts";
  breezeRunner = pkgs.writeShellScript "breeze-tts-run" ''
    set -eu
    state=${lib.escapeShellArg "${dataDir}/selected-model"}
    model=${lib.escapeShellArg cfg.breeze.model}
    if [ -r "$state" ]; then
      selected="$(head -n 1 "$state" || true)"
      if [ -n "$selected" ] && [ -f "$selected" ]; then
        model="$selected"
      fi
    fi
    exec ${cfg.breeze.package}/bin/breeze-server "$model" \
      --host 127.0.0.1 --port ${toString cfg.breeze.port} \
      --parallel ${toString cfg.breeze.parallel} \
      --split-chars ${toString cfg.breeze.splitChars} \
      ${lib.optionalString cfg.breeze.webUi.enable "--webui"} \
      --voices-dir ${lib.escapeShellArg "${dataDir}/voices"}
  '';
  # 开机竞态（2026-12-28）：breeze-tts 常与 amdgpu 初始化撞在同一秒
  # （13:41:02 服务启动，同一秒 `[drm] Initialized amdgpu` 才完成），
  # Vulkan 枚举不到设备 → 静默回落 `backend: CPU`（日志里连
  # `ggml_vulkan: Found 1 Vulkan devices` 都没有）。重启服务即恢复。
  # 启动前等到 `vulkaninfo --summary` 真能列出 GPU0（最多 30 秒），超时也放行。
  breezeWaitGpu = pkgs.writeShellScript "breeze-tts-wait-gpu" ''
    for i in $(${pkgs.coreutils}/bin/seq 1 150); do
      if ${pkgs.vulkan-tools}/bin/vulkaninfo --summary 2>/dev/null | ${pkgs.gnugrep}/bin/grep -q 'GPU0'; then
        exit 0
      fi
      ${pkgs.coreutils}/bin/sleep 0.2
    done
    echo "breeze-tts: Vulkan GPU not ready after 30s; starting anyway (may fall back to CPU)" >&2
    exit 0
  '';
  # 用量环（dsh-api-balance）的用户配置文件。NixOS 声明式配置实际生成这份
  # 用户目录文件；普通 Linux 用户也可以手写同一份 schema（env 仍兼容且优先）。
  pluginConfig = {
    source = "nixos";
    devMode = cfg.devMode;
    voice = {
      endpoint = "http://127.0.0.1:${toString cfg.breeze.port}";
      id = cfg.voiceId;
      service = "breeze-tts";
      modelState = "${dataDir}/selected-model";
      defaultModel = cfg.breeze.model;
      modelDirs = "${dataDir}/models";
    };
  };
  pluginConfigFile = pkgs.writeText "dsh-api-balance-config.json" (builtins.toJSON pluginConfig);
in
{
  options.services.dsh-voice = {
    enable = lib.mkEnableOption "语音播报（Web UI + Telegram 共用的 TTS 网关）";

    breeze = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "启用本地 Breeze-TTS（Vulkan）。关掉则只用浏览器自带 TTS。";
      };
      port = lib.mkOption {
        type = lib.types.port;
        default = 8605;
        description = "Breeze 本体端口（只监听 127.0.0.1）。她 2026-11-15 定的。";
      };
      parallel = lib.mkOption {
        type = lib.types.ints.positive;
        default = 2;
        description = ''
          并发槽数。**不是越大越好**：文档说 chunk-first 会在「GPU too busy」时
          自己变大，4 个流抢 GPU 只会让首块更晚。她 2026-11-17 从 1 提到 2。
        '';
      };
      splitChars = lib.mkOption {
        type = lib.types.ints.positive;
        default = 1000;
        description = ''
          切片长度。**这是流式能不能用、以及「语气是不是连贯」的关键**：
          文档说「Each piece starts a new prompt」——每段重新起 prompt 就是重新起调。
          100/300 时她听出「明显的两种声线」。1000 通常只切 1-2 段。
        '';
      };
      webUi = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Breeze 自带的 web UI（`--webui`）。**loopback 上始终可访问**；
            `exposePort` 决定要不要给局域网。
          '';
        };
        exposePort = lib.mkOption {
          type = lib.types.nullOr lib.types.port;
          default = 8626;
          description = ''
            局域网访问端口。`null` = 只在本机。

            为什么单开一个端口而不是挂到 8625 下面：8625 是 dsh 的 vhost，
            Breeze 的 UI 与 dsh 的认证边界不同——**混在同一个 vhost 里，
            等于让「能看语音界面」的人自动获得 dsh 的访问面**。分开之后
            哪个端口能做什么是一目了然的。

            同理，这里**不带 `autoAuth`**：Breeze 的 web UI 是给人试听和
            调音色用的，它不需要 dsh 的 token，也不该替它注入。
          '';
        };
      };
      modelVersion = lib.mkOption {
        type = lib.types.enum [ "f16" "q8_0" "q8_0-dd2" "q8_0-dd4" "q6_k" "q4_k" "q4_k-dd2" ];
        default = "q8_0";
        description = ''
          **量化档**（不是「官方/非官方」——官方只有一个来源）。

          | 档 | 大小 | 说明 |
          |---|---|---|
          | `f16` | 6.28 GB | 无损参考档 |
          | `q8_0` | **3.57 GB** | **默认。她一直在用的这一档** |
          | `q8_0-dd2` / `q8_0-dd4` | 3.32 / 3.40 GB | codebook 的另一套处理 |
          | `q6_k` | 3.07 GB | 省显存一档 |
          | `q4_k` / `q4_k-dd2` | 2.54 / 2.46 GB | 最省，质量明显下降 |

          注意：包内**只给 `q8_0` 钉了 hash**，其余档构建时会停在 mismatch
          并打印真值——那是故意的，抄来的 hash 错了也能构建成功，
          而错的内容只会表现为「音色有点怪」，只有听的人能发现。
        '';
      };
      model = lib.mkOption {
        type = lib.types.path;
        # **文件名由包报（`passthru.modelFile`），路径在这里拼。**
        #
        # 反过来做会踩一个静默坑：包里的 `passthru.modelPath` 若用
        # `placeholder "out"`，那个 placeholder 只有在**包自己的 builder 里**
        # 才指向 `$out`；被插进 systemd unit 的文本时，它会指向**unit** 的
        # store 路径（实测：`…-unit-breeze-tts.service/share/breeze-tts/…`，
        # 那个路径不存在）。服务启动报「模型文件不存在」，看不出是拼错。
        #
        # 而 `${cfg.breeze.modelPackage}` 求值出来就是那个 derivation 的
        # outPath 字符串，不随上下文变。
        default = "${cfg.breeze.modelPackage}/share/breeze-tts/${cfg.breeze.modelPackage.passthru.modelFile}";
        defaultText = lib.literalExpression "''${cfg.breeze.modelPackage}/share/breeze-tts/''${cfg.breeze.modelPackage.passthru.modelFile}";
        description = "GGUF 模型文件路径。默认取 modelPackage 里的那一份。";
      };
      modelPackage = lib.mkOption {
        type = lib.types.package;
        default = pkgs.callPackage ../packages/breeze-tts-model.nix { modelVersion = cfg.breeze.modelVersion; };
        defaultText = lib.literalExpression "pkgs.callPackage ../packages/breeze-tts-model.nix { inherit modelVersion; }";
        description = "提供 GGUF 的派生。默认按 modelVersion 现取，**构建时自动下载**。";
      };
      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.callPackage ../packages/breeze-tts.nix { };
        defaultText = lib.literalExpression "pkgs.callPackage ../packages/breeze-tts.nix { }";
        description = ''
          Breeze 运行时。2026-11-27 起走 NixKits 的 `packages/breeze-tts.nix`
          （官方 release 预编译件 + autoPatchelf），不再用 `~/.local/share`
          里手工 patchelf 过的那份。

          旧路径留下的注释仍然成立、但**不再是必须的**：那时二进制是从 tarball
          解压的通用 Linux 构建，在 NixOS 上跑不起来（要 `/lib64/ld-linux`），
          所以用 patchelf 改过 interpreter 与 rpath。现在这个由打包流程做。
        '';
      };
    };

    voiceId = lib.mkOption {
      type = lib.types.str;
      default = "g41";
      description = ''
        已注册的音色 id（Breeze `--voices-dir` 里的 .breeze 文件）。
        设了它就不必每次传参考音频——参考已经编码进那个文件。
      '';
    };

    devMode = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        是否允许用量环插件的隐藏开发者模式（关于页连续点击版本号解锁）。
        false 会写入配置文件的 `devMode: false`，强制禁用开发者模式；
        此时连续点击版本号只会给出提示。
      '';
    };

    referenceAudio = lib.mkOption {
      # **类型是 str 不是 path**（2026-11-15 实测发现的）。
      #
      # Nix 的 `path` 类型会把文件**内容复制进 /nix/store**——eval 出来的
      # ExecStart 里直接出现 `/nix/store/...-g41-reference.wav`。
      # 参考音频和文稿是「身体的私密部分」，不该进 store（更不该随 build 记录流出去）。
      # 用 str：Nix 只把它当路径字符串，Breeze 启动时才读原文件。
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        参考音频。**只在 voiceId 为空时使用。**
        默认指向 Kitsunome 仓库里那份（她 2026-11-13 提供，来由见 voice/README.md）。
        **不进插件、不进浏览器。**
      '';
    };

    referenceTextFile = lib.mkOption {
      # 同 referenceAudio：**str 不是 path**，内容不入 store。
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        参考音频的**逐字文稿**文件路径。

        **这里只写路径，内容不写进来**——那句话是「身体的私密部分」，
        不该进 `/etc/nixos` 的 git 历史。Breeze 启动时从文件读。
      '';
    };

    autoSpeak = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        自动播报：每条回复完成后自动念。

        **默认关闭**（她 2026-11-15 的原话：「方便自己也不麻烦别人」）。
        手动模式（每条回复旁的小喇叭）永远可用，不受这个开关影响。
      '';
    };

    telegram = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Telegram 每条消息附带语音（`/voice on|off|auto` 可运行时切换）。";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # ── Breeze 本体 ──────────────────────────────────────────────────
    #
    # 二进制是从官方 release 解压的通用 Linux 构建，**在 NixOS 上跑不起来**：
    # 它要 `ld-linux-x86-64.so.2`，而 NixOS 没有 /lib64。2026-11-13 用 patchelf
    # 改过 interpreter 和 rpath——**那两个改过的文件必须一起保留**，
    # 从 tar.gz 重新解压会退回跑不起来的状态。
    systemd.user.services.breeze-tts = lib.mkIf cfg.breeze.enable {
      description = "Breeze-TTS-2 本地语音合成（Vulkan）";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        # **--split-chars 1000 是流式能不能用的关键**（2026-11-17 实测）。
        #
        # 文档：「| --split-chars | 600 | Default length long text is broken up at.
        #         0 sends the whole thing through in one pass. |」
        #
        # 默认 600，而插件最多送 500 字 —— **它从不切片，一次性生成整段 47 秒音频
        # 再一次性吐出来**。实测首块 28785ms、总耗时 28981ms，首块几乎等于全程。
        # 切到 1000 之后它才会「生成一段、发一段」。
        #
        # **但不能小**：docs/performance.md 写着「Each piece starts a new prompt」
        # ——每段重新起 prompt 就是重新起调。100 和 300 时她听出「明显的两种声线」
        # 和「语气浮动巨大」，就是这个。
        #
        # **首块延迟不受这个参数影响**（实测 100/300/600 都是 250ms 左右，
        # 因为 chunk-first=1，第一帧就发）。所以我之前为了流式把它调小，
        # 是没必要的牺牲。1000 时我们的文本（≤2000 字）通常只切 1-2 段。
        #
        # **--parallel 2（不是 4）**：文档说 chunk-first 会在
        # 「GPU too busy」时自己变大 —— 4 个流抢 GPU 只会让首块更晚。
        #
        # **--parallel 4**（2026-11-15 从 1 提到 2，2026-11-17 提到 4）：
        # Breeze 默认单槽，一个请求在生成时第二个直接被 409 拒掉
        #（docs/performance.md：「409 from the HTTP routes | Every slot is taken」）。
        # 前端 abort 只是不再等，服务端那次生成仍在跑——所以连点两下必定 409。
        # 提到 4 是因为句队列会同时开两个请求，再叠上流式重试就撞满了；
        # 每个槽约 700MB 显存（q8_0），8060S 的 UMA 吃得下。
        # **必须给出 Vulkan ICD 的位置**（2026-11-23 定位）。
        #
        # 症状：她报「流式一卡一卡的」，但功能正常。
        # 查下来 Breeze 本次开机回落到 CPU 后端：
        #     backend: CPU, sample rate: 24000
        #     warm up 从 10:43:55 拖到 12:48:40，first audio 稳定 2500-3600ms
        # 而 11-15 那次是 `backend: Vulkan0`，首块 187ms——**差 13 倍**。
        #
        # 根因：本机 **`/run/opengl-driver` 整个目录不存在**（没启用硬件图形栈），
        # 于是 Vulkan loader 找不到 ICD，Breeze 静默降级到 CPU。
        # llama-cpp 走 ROCm，不依赖 ICD，所以它一直有 GPU——**这就是为什么
        # 「GPU 上明明有进程，TTS 却慢」看着很矛盾**。
        #
        # mesa 的 radeon ICD 在 store 里就有，直接把路径给它。手动带上这一条
        # 重启，日志立刻回到 `ggml_vulkan: Found 1 Vulkan devices` +
        # `backend: Vulkan0`，首块 169-187ms。
        Environment = [
          "VK_ICD_FILENAMES=${pkgs.mesa}/share/vulkan/icd.d/radeon_icd.x86_64.json"
          "VK_DRIVER_FILES=${pkgs.mesa}/share/vulkan/icd.d/radeon_icd.x86_64.json"
        ];
        # **`/bin/` 不能少**（2026-11-27 实机栽过）：
        # `package` 从「一个放二进制的目录」换成了「derivation」，
        # 而 derivation 的结构是 `$out/bin/…`。写成 `${pkg}/breeze-server`
        # 时 systemd 报的是一条会误导人的错：
        #     Unable to locate executable '…-breeze-tts-0.1.7/breeze-server':
        #     No such file or directory
        # 它说的是「解释器/文件不存在」，而真实原因是**路径少了一层**——
        # `ls` 那个目录能看见 bin/，所以很容易以为包构建坏了。
        # ExecStart 走 wrapper：它从状态文件读运行时选中的模型，读不到/无效时
        # 回退声明式 `cfg.breeze.model`。dsh-api-balance 设置里切换模型时写状态
        # 文件并 `systemctl --user restart breeze-tts`。
        # 开机时 GPU 还没就绪就启动会静默回落 CPU，先等 Vulkan 能列出 GPU。
        ExecStartPre = "${breezeWaitGpu}";
        ExecStart = "${breezeRunner}";
        Restart = "on-failure";
        RestartSec = "5s";
        # 3.4 GB 模型 + Vulkan 上下文；给足但不无限
        MemoryMax = "8G";
        WorkingDirectory = dataDir;
      };
    };

    # ── 给插件与 Telegram 的运行时开关 ───────────────────────────────
    #
    # 这两个值不写进插件的代码，而是由 dsh profile 读环境变量后再决定行为。
    # 换机器只改这里，插件不动。
    environment.sessionVariables = {
      DSH_VOICE_ENDPOINT = "http://127.0.0.1:${toString cfg.breeze.port}";
      DSH_VOICE_AUTO = if cfg.autoSpeak then "1" else "0";
      DSH_VOICE_ID = cfg.voiceId;
      DSH_VOICE_SERVICE = "breeze-tts";
      DSH_VOICE_DEFAULT_MODEL = cfg.breeze.model;
      DSH_VOICE_MODEL_STATE = "${dataDir}/selected-model";
      DSH_VOICE_MODEL_DIRS = "${dataDir}/models";
    };
    # **插件读的是 DSH 服务的进程环境，不是登录 shell 的 sessionVariables**：
    # 2026-12-22 实测 dsh.service 的 environ 里原本没有 DSH_VOICE_ENDPOINT
    # （插件只是靠默认值 8605 碰巧正确），所以这里必须显式注入 dsh 服务。
    # 用通用的 systemd 服务 environment 选项挂到 dsh.service 上：本模块可以
    # 单独在 module-eval fixture 里求值，不依赖 dsh 模块也出现在该配置中。
    systemd.services.dsh.environment = lib.mkIf (cfg.breeze.enable && (config.nixkits.dsh.enable or false)) {
      DSH_VOICE_ENDPOINT = "http://127.0.0.1:${toString cfg.breeze.port}";
      DSH_VOICE_AUTO = if cfg.autoSpeak then "1" else "0";
      DSH_VOICE_ID = cfg.voiceId;
      DSH_VOICE_SERVICE = "breeze-tts";
      DSH_VOICE_DEFAULT_MODEL = cfg.breeze.model;
      DSH_VOICE_MODEL_STATE = "${dataDir}/selected-model";
      DSH_VOICE_MODEL_DIRS = "${dataDir}/models";
    };
    # 声明式配置同时落到用户配置目录（权限 600）。preStart 以 dsh 服务用户
    # 运行，HOME 已由 nixkits.dsh 指向真实用户家目录。
    systemd.services.dsh.preStart = lib.mkIf (cfg.breeze.enable && (config.nixkits.dsh.enable or false)) ''
      install -d -m 700 "$HOME/.config/dsh-api-balance"
      install -m 600 ${pluginConfigFile} "$HOME/.config/dsh-api-balance/config.json"
    '';

    # ── Breeze web UI 的局域网入口（2026-11-27 她要求的「前端服务代理」）──
    #
    # 照 dsh 那套 8625 的形状，但**故意不复用它的 vhost**：
    #   · 8625 走 dsh 的 token 与 autoAuth，Breeze 的 UI 不需要也不必知道 token；
    #   · Breeze 的 web UI 是试听/调音色用的工具页，暴露面比 dsh 小得多。
    # 合成一个 vhost 会让「谁能看语音界面」自动等于「谁能进 dsh」。
    #
    # 依赖 `services.lighttpd.enable`：本模块不自建实例，只往已有的那份
    # 追加 vhost 与所需模块（`enableModules` 是 listOf，会拼接）。
    assertions = lib.optional (cfg.breeze.enable && cfg.breeze.webUi.enable && cfg.breeze.webUi.exposePort != null) {
      assertion = config.services.lighttpd.enable;
      message = "services.dsh-voice.breeze.webUi.exposePort 需要 services.lighttpd.enable = true（与 nixkits.dsh.reverseProxy 同一前提）";
    };

    services.lighttpd.enableModules = lib.mkIf (cfg.breeze.enable && cfg.breeze.webUi.enable && cfg.breeze.webUi.exposePort != null) [
      "mod_proxy"
      "mod_setenv"
    ];

    services.lighttpd.extraConfig = lib.mkIf (cfg.breeze.enable && cfg.breeze.webUi.enable && cfg.breeze.webUi.exposePort != null) ''
      # Breeze web UI —— 局域网访问。**只反代 UI，不反代 /v1**：
      # 推理接口留在 loopback 上，插件走 DSH_VOICE_ENDPOINT 直连。
      # 把 /v1 也暴露出去等于给同一网段开一个「随便调模型」的入口，
      # 而她的需求只是「手机上能打开试听页」。
      $HTTP["remoteip"] =~ ".*" {
        # **双栈要并列两块**（2026-11-27，理由见 modules/dsh.nix 里 8625 那段：
        # `[::]` 不会顺带收 v4，改成它会让 IPv4 彻底连不上）。
        $SERVER["socket"] == "0.0.0.0:${toString cfg.breeze.webUi.exposePort}" {
          proxy.server = ( "" => ( ( "host" => "127.0.0.1", "port" => ${toString cfg.breeze.port} ) ) )
          # 音频是流式回来的：默认 `stream-response-body = 0` 会先把整段
          # 收完再发，界面点一下要等十几秒才出声（2026-11-17 在 dsh 那侧
          # 实测过同一条：直连 283ms、经反代 28s）。
          server.stream-response-body = 1
        }

        # IPv6 的第二个监听，与上面的 v4 块并列、内容相同。
        $SERVER["socket"] == "[::]:${toString cfg.breeze.webUi.exposePort}" {
          proxy.server = ( "" => ( ( "host" => "127.0.0.1", "port" => ${toString cfg.breeze.port} ) ) )
          server.stream-response-body = 1
        }
      }
    '';
  };
}
