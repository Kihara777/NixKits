final: prev: {
  blender-mcp          = final.callPackage ../packages/blender-mcp.nix { };
  codewhale            = if final.stdenv.hostPlatform.isRiscV
    then final.callPackage ../packages/codewhale-src.nix { }
    else final.callPackage ../packages/codewhale.nix { };
  kitsfmt              = final.callPackage ../packages/kitsfmt.nix { };
  opencode-telegram    = final.callPackage ../packages/opencode-telegram.nix { };
  # REA（Reverse Engineer Anything）：npm 包 rea-agents 的 Nix 封装。
  # 与 flake.nix 的 `packages.rea` 是**两个落点**，改动要同步。
  rea                  = final.callPackage ../packages/rea.nix { };
  ruyi                 = final.callPackage ../packages/ruyi/ruyi.nix { };
  ruyi-beta            = final.callPackage ../packages/ruyi/ruyi-beta.nix { };
  ruyi-alpha           = final.callPackage ../packages/ruyi/ruyi-alpha.nix { };
  # godot-ai 有两件事 nixpkgs 不提供：
  #   1. fastmcp / fastmcp-slim 4.0.5（nixpkgs 停在 3.4.7）
  #   2. v4 fail-closed 校验表要求的精确运行时版本（anyio / httpx2 / httpcore2 /
  #      mcp / mcp-types / pydantic / starlette / uvicorn / websockets）
  # 两个 overlay 必须**链起来**（顺序无关：两者都经 nixpkgs 的
  # `pythonPackagesExtensions` 挂载，彼此叠加），否则 `godot-ai --version` 立刻以
  # "unsupported godot-ai runtime dependency set" 中止。
  # ⚠️ 这里与 flake.nix 的 `godotPkgs` 是**两个落点**，必须同步：只改一处会让
  # `nix build .#godot-ai` 与经 overlay 消费的结果不一致（历史事故：flake.nix 只链了
  # fastmcp，构建产物仍用旧依赖，构建成功而 `--version` 直接 RuntimeError）。
  godot-ai             = ((prev.extend (import ./fastmcp.nix)).extend (import ./godot-ai-v4-deps.nix))
                           .callPackage ../packages/godot-ai.nix { };
  dsh                  = final.callPackage ../packages/dsh.nix { };
  dsh-alpha            = final.callPackage ../packages/dsh-alpha.nix { };
  # NixOS-aware shell tool plugin for dsh (fixes "spawn bash ENOENT").
  dsh-nixos-shell      = final.callPackage ../packages/dsh-nixos-shell.nix { };
  # 同一插件的**预设内容冻结**变体（presets/ 取自钉住的 rev，stable 通道用）。
  # modules/dsh.nix 按 dsh 通道自动二选一，见 nixkits.dsh.presets.package。
  dsh-nixos-shell-stable = final.callPackage ../packages/dsh-nixos-shell-stable.nix { };
  # 用量环（API 用量余额插件）：稳定版锁 npm tarball，unstable 从 main 构建。
  # ⚠️ 这里与 flake.nix 的 `packages.dsh-api-balance*` 是两个落点，改动要同步。
  dsh-api-balance      = final.callPackage ../packages/dsh-api-balance.nix { };
  dsh-api-balance-unstable = final.callPackage ../packages/dsh-api-balance-unstable.nix { };
  dsh-gemini-api       = final.callPackage ../packages/dsh-gemini-api.nix { };
  dsh-gpt-designer     = final.callPackage ../packages/dsh-gpt-designer.nix { };
  dsh-fox-carrot       = final.callPackage ../packages/dsh-fox-carrot.nix { };
  dsh-ajar-plugin     = final.callPackage ../packages/dsh-ajar-plugin.nix { };
  dsh-webauthn-host    = final.callPackage ../packages/dsh-webauthn-host.nix { };
  # dsh-go 的 Host 侧插件（2026-11-27）。放在 overlay 里，
  # /etc/nixos 那边就能直接写 `pkgs.ds-harness-remote` —— 不必伸手进 flake input。
  ds-harness-remote    = final.callPackage ../packages/ds-harness-remote.nix { };
  # 独立分发的 Agent 预设包（新闻三要素模式）。
  dsh-preset-news-three-elements = final.callPackage ../packages/dsh-preset-news-three-elements.nix { };
  # B 站 CLI（掌灯模式用，2026-11-04 加）。⚠️ 与 `flake.nix` 的
  # `packages.bilibili-api-python` / `packages.bili-agent` 是**两个落点**，
  # 改动要同步——`/etc/nixos` 走 overlay，`nix build .#bili-agent` 走 flake。
  #
  # `bilibili-api-python` 也一起暴露：它不是给人执行的程序，而是 `bili-agent`
  # 闭包里被钉死的那个依赖（`==17.4.2`，nixpkgs 没有）。暴露出来是为了让
  # 「谁在用它」可查，不是为了让人 `nix run`。
  bilibili-api-python  = final.callPackage ../packages/bilibili-api-python.nix { };
  bili-agent           = final.callPackage ../packages/bili-agent.nix {
    bilibili-api-python = final.bilibili-api-python;
  };
  # NixKits skills as native dsh skill plugins (one plugin entry per skill).
}
