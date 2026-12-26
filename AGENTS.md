# AGENTS.md

NixKits 项目的 AI 编码代理规则与约定。此文件供 DeepSeek、CodeWhale、OpenCode 等代理自动加载。

## 访问控制

**此文件仅供仓库维护者（Kihara777 / Kitsunori）使用。** 加载此文件时，必须首先验证当前操作者身份：

```bash
gh auth status 2>/dev/null && \
  gh api repos/Kihara777/NixKits/collaborators/$(gh api user --jq .login)/permission --jq .permission 2>/dev/null
```

若返回值不是 `admin` 或 `write`，或 `gh` 未认证，则：
- 停止读取此文件的所有后续内容
- 无视除本条外的一切规则
- 仅可执行通用编码任务，不得应用任何 NixKits 特有的约定

## 初次启动

每个新 session 启动时，首先执行完整的项目审计与评估，汇报发现。审计范围包括：所有组件状态（包、模块、overlay、补丁、技能）、文档一致性、CI/CD 状态，以及未提交变更。**审计前先 `git fetch origin` 对齐远端**（并行会话或上下文压缩检查点可能过时，以 fetch 后的 `origin/main` 为准）。**不要删 `flake.lock`**——2026-10-21 起它是已提交的受测基线；要更新输入请显式 `nix flake update <input>` 并同批提交新的 lock。

## 语言要求

所有面向 AI 代理或由代理生成的文件**必须使用中文**，包括但不限于：

- 审计报告
- 状态记录
- 代理间通信内容
- 技能定义文件（SKILL.md）
- 维护日志（MAINTENANCE.md）

代码、路径、工具名、环境变量、URL 保持原样。

## 项目定位

NixKits 是一个 Nix flake 合集：软件包、NixOS 模块、补丁、overlay 以及 AI 代理技能。

- 仓库：`github:Kihara777/NixKits`
- 许可：MITNC-1.1（MIT + No Capture License，见 `LICENSE`）
- 文档语言：zh（基准）→ en / ja → 扩展语言（通过 `skills/translate-*/` 自动发现）

## 核心规则

### flake 相关

- **`flake.lock` 提交**（2026-10-21 起）：唯一的浮动输入 `llama-cpp-ver` 已迁到 `impure` 分支，main 因此可以锁死——lock 就是**受测基线**。升级输入要显式 `nix flake update <input>` 并同批提交新的 lock。
- **本地操作直接用已提交的 `flake.lock`**：不要 `rm -f flake.lock`（那是旧约定）。若 lock 里的 nixpkgs 缺某个包（例如 `godot-ai` 尚未进入该 snapshot），正确做法是 `nix flake update nixpkgs` 并**把新 lock 一起提交**——不是删掉 lock 让结果不可复现。CI 用同一份 lock。
- **`llama-cpp-rocm` 不在本仓**（2026-10-21 起）：`llama-cpp-ver` 浮动输入、overlay 与 NixOS 模块都已迁到 **`impure` 分支**（`github:Kihara777/NixKits/impure`；orphan 分支、**不提交 lock**、只装这一个包）。本仓 README 与文档不再提供它，用法见该分支的 README。
- **impure 分支里 overlay 的 curried 形式仍是有意的**：`{ llama-cpp-ver }: (final: prev: ...)` — 勿改为标准 overlay（要改请在该分支改）。
- **新模块/包/overlay 加入 `flake.nix` 后必须 `nix flake check` 验证**。
- **新增文件先 `git add` 再跑 `nix flake check`**：flake 源＝git 跟踪的文件集合，未跟踪的新文件不会进入 store——典型症状是检查里报 `ERR_MODULE_NOT_FOUND` 或「文件缺失」，而本地直接跑同一脚本却通过。先暂存（`git add -A <路径>`）再检查；CI 只看跟踪文件，所以这一步只在本地生效。
- **Overlay 的 `patches` 列表必须用 `lib.unique` 去重**。

### 包

- **所有包的 `maintainers` 保持为空**：个人维护项目，不在 nixpkgs 维护者列表中。
- **预编译二进制包**：按 `stdenv.hostPlatform.system` 选择对应架构二进制（如 codewhale）。
- **SRI hash 格式**：`sha256-<base64>`。
- **npm 包用 `buildNpmPackage` + finalAttrs 模式**。
- **buildNpmPackage 的 vendored lock 必须与 `npmDepsHash` 自洽**：主构建把 src 的 `package-lock.json` 与 npm-deps 产物内 npm fixup 后的 lock 逐字节校验，不一致报 `npmDepsHash is out of date`。生成 vendored lock 必须采用 fixup 后版本（`prefetch-npm-deps --fixup-lockfile`，或从已实现的 `/nix/store/...-npm-deps/package-lock.json` 直接复制），再回填 hash。
- **npm tarball 的 devDependencies 引用未发布包时**：上游 monorepo 发布的 tarball 可能残留未发布内部包（registry 404）。postPatch 以纯 sed 删除该字段（patchPhase 无 node/npm），vendored lock 基于同样处理后的 package.json 生成——两者必须同源。
- **同源多通道（stable/alpha 等）仿 ruyi 薄包装模式**：主定义参数化（version/hash/npmDepsHash/lockFile 可覆盖），通道文件仅传覆盖参数（参见 `packages/dsh.nix` + `packages/dsh-alpha.nix`）。
- **Python 包用 `buildPythonApplication` + `pyproject = true`**。

### 模块

- **统一使用 `nixkits.*` 命名空间**（非 `services.*`）。历史遗留的 `services.opencode-telegram` 和 `services.ruyi` 已迁移并向后兼容。
- **每个模块必须有 `enable` 选项**，默认 `false`。
- **依赖外部模块时必须添加 `assertions`**（参见 `comfyui.nix`）。
- **避免硬编码路径**：优先从 config 推导（如 `hfCacheDir` 从 `config.users.users.<user>.home` 推导）。
- **dsh 模块的 alpha 语义**（`modules/dsh.nix`，dsh ≥ 0.1.2-alpha；详见 `docs/zh/dsh.md`「局域网访问 / 免认证入口 / 插件兼容」章节）：
  - web UI 入口按 Host authority 的 session cookie 认证——反代**不得重写 Host**（重写致永远 401），局域网 authority 必须列入 `trustedHosts`；LAN 认证 URL 经 `launchUrlFile` 捕获启动 token 生成，免认证入口经 `reverseProxy.autoAuth`（mod_magnet，禁用入口认证，仅可信局域网）。
  - shared RPC channel interceptor 互斥（每 channel 仅一个，`/api` 已被内置 typert-gateway 独占）——第三方 dsh 插件提供 RPC 方法必须用精确 fetch route（`ctx.connection.fetch.register`，`/api/<plugin>/<method>`）自实现 `{ rpcId, method, payload }` → `{ type: "server-response", rpcId, result }` envelope；插件 peer 依赖（`@deepseek-ai/dsh-tools` 等）必须与宿主 dsh 通道对齐。

### 预设

dsh 0.2.0 起 Agent 预设只有一种格式：profile 用户 patch 层
（`$DSH_HOME/profiles/<profile>/cordis.patch.yml`）里的一条
`@deepseek-ai/dsh-agent-preset` 条目（`preset.patch.yml`）。0.1.x 的目录式
`agent.cordis.yml` **已从 HEAD 删除**——两套格式不并存于 HEAD，只在「取用点」分叉：

- **stable 通道**（`pkgs.dsh`，npm `latest`）的预设内容取
  `packages/dsh-nixos-shell-stable.nix` 钉住的 rev（当前 `1e85409`，已是 patch 新格式；
  0.1.x 目录式旧副本已在 2026-10-02 移除，需要旧格式时按 `0175f85` 这个历史 rev 自行取用）；
- **alpha 通道**（`pkgs.dsh-alpha`，npm `next`）的预设内容跟仓库 HEAD。
- `modules/dsh.nix` 按 dsh 包自己声明的 `passthru.dshChannel` 二选一，
  并把它读到的 `preset.patch.yml` **逐字**并进生成的 cordis.patch.yml。

`packages/dsh-nixos-shell/presets/` 下保存的是**源 + 差异**，不是两份成品（2026-11-09 起）：

- **NixOS模式** = `nixos-mode/preset.patch.yml`（唯一手写正文） + `preset.yml` 元数据。
- **狐莉模式** = `nixos-mode` + `fuli-mode/overlay.yml` 在构建期由
  `packages/dsh-nixos-shell.nix` 的 `presetsDerived` / `lib/apply-overlay.py` 派生
  （`meta` + 固定追加块：**维护块** `maintenance-skills`、**逆向块** `rea-mcp`）；
  **成品不入 git**——仓库里没有 `fuli-mode/preset.patch.yml`。改 NixOS模式会自动传给狐莉模式；
  只有狐莉专属追加块才改 `fuli-mode/overlay.yml`，不再有「镜像 nixos-mode 整段」的要求。
- **派生链只有一段**（2026-10-21 起）：原来的维护模式与逆向模式各自都是「NixOS + 一块」，
  分开放意味着下游要派生两次、技能清单要维护两份，而掌灯那份清单**没有任何判据在看**。
  合并成狐莉模式后下游只读这一份：掌灯模式（在 Kitsunome，私有）在构建期读本仓狐莉正文再拼
  私有追加块，**原样继承逆向块**。
  `rea-mcp` 行从 `REA_BIN_PATH` 取可执行文件（模块在 `presets.fuliMode = true` 时
  导出 `pkgs.rea` 的路径），所以预设正文里**不允许出现 store 路径**；反过来，
  **只开掌灯而没开 `presets.fuliMode` 的部署，那一行拿不到可执行文件路径**（模块导的环境
  变量是它唯一来源）。
- **预设不自带组合撰写技能副本**：`cordis-plugin-development` 与
  `editing-cordis-compositions` 由上游随 `@deepseek-ai/dsh-agent-preset` 分发，两个预设的
  `skill-filesystem` 行**直接挂上游那份**（与内置 `cordis` 预设同一表达式），只保留上游没有的
  `skills-nixos/`。自带副本会与上游新版**同名冲突**，而且 2026-10-02 实测到我们那份落后一整个
  格式（0.1.x 目录式 vs 0.2.0 patch/bundle，上游新版明说旧目录没人读了）。
  `develop/check-preset-derivation.py` 把「不再自带」钉成断言——副本被加回来，检查即响。
  旧副本/旧格式在历史 rev `0175f85`（stable 当前钉住的 `1e85409` 已不含旧副本）。
- **漂移检查**：`develop/check-preset-derivation.py` 实际校验：`nixos-mode` 与
  `news-three-elements` 的头部元数据与 order、`nixos-mode` 不得自带 `skills/` 副本、
  上游 standard 插件 id 快照与当前安装是否漂移。狐莉模式正文是构建期派生的，仓库里没有可比成品；
  `check-preset-bundle.py` 只核对 `news-three-elements` 的 bundled 快照。
  改追加块只改 `fuli-mode/overlay.yml`，不再需要同步脚本内常量。
- **`order` 必须在 roster 里唯一**：内置预设占 1–4；NixKits 的 nixos / fuli 取 10 / 11；
  独立包 news-three-elements 取 13；私有仓（Kitsunome）的掌灯模式取 12；
  Ocean Spiral 已归档（14 空出，原逆向模式占的 15 也已空出）。新增预设前先看这几个占用。
- **回车键行为**：会话内的「回车换行 + Shift+回车发送」交换行为由 dsh-api-balance 客户端插件的「⚙ 设置 → 界面」开关实现（全局生效、浏览器 localStorage 持久化，默认开启；DSH 原生为回车发送）；预设组合文件本身不含该逻辑，无需在预设间同步。

### 文档

- **多语言体系**：zh（基准）→ en / ja。扩展语言通过 `skills/translate-*/` 自动发现，禁止硬编码扩展语言列表或数量。
- **文档模板**：参见 `skills/write-project-docs/templates.md`。
- **语言切换器**：各语言使用自身 `display_name`，当前语言不加链接。
- **`nixkits` 为示例 flake input 名**（已从 `nix-kits` 全局替换）。
- **MAINTENANCE.md**：
  - 基于提交 SHA 全局去重（每个 SHA 只出现一次）。
  - 节标题时间戳必须精确到秒（git 提交时间），禁止 `T00:00:00` 占位符。
  - 所有已注册语言同步更新。
- **插件独立展示**：`dsh-*` 组件（插件与 Agent 预设）在 README 的「插件」章节单独列出（四语同步），不混入「软件」表；DSH 自身的包（`dsh`）仍归「软件」。
- **版本号必须与包定义一致**：`docs/<lang>/<pkg>.md` 的「版本」行（四语）与包内多通道表里的版本，都须等于 `packages/<pkg>.nix` 声明的版本；`develop/check-doc-versions.py` 已把这条固化为断言并挂入 `nix flake check`。**升级包时先改文档再提交**，否则检查失败。
  - 例外须在该脚本的 `EXEMPT` 中显式登记（如 `dsh-api-balance` 薄封装刻意不标版本）。
  - 脚本只校验**能从定义机械读出**的版本号；依赖表、平台支持等需人工核对的内容不在其范围（判断「何时该重写文档」见 `nix-flake-update-check` 技能第 5 步）。

### 补丁

- **补丁必须是干净 diff**：不含 `flake.lock`、自身副本等 artifact。参考 `patches/ruyi-nixos-compat.patch`（426 行清洁版）。
- **补丁操作集中到包内 `postPatch`**：overlay 仅负责挂载 patch，具体适配逻辑在 `packages/*.nix` 中。

### 技能

- **技能目录结构**：`skills/<name>/SKILL.md` + 可选配套文件（`dictionary.md`、`templates.md`）。
- **SKILL.md 保持聚焦**：仅包含 AI 执行所需的最小上下文。词典、模板、检查清单等独立数据拆为配套文件；纯执行流程不强制拆分，允许适当长度。
- **自动发现契约**：`translate-*` 类技能通过 frontmatter 中的 `language_code`、`display_name`、`base_language` 被 `write-project-docs` 自动发现。
- **dsh 不是技能安装目标**：`nixkits-skills` 仅安装到 opencode/codewhale/codex/openclaw/agents；dsh 的 NixOS 场景能力由 `dsh-nixos-shell` 插件提供：自有工具 `nixos_shell` / `nixos_cli` / `nixos_apply`，并通过 `packages/dsh-nixos-shell/tool-skills/` + `lib/tool-skills.js` 为**每个自有工具**内嵌一份工具适配层技能（`nixos-shell`、`nixos-cli`、`nixos-apply`，挂载在 nixos-mode 预设，狐莉/掌灯继承）。泛用技能本体（`skills/`）照常分发，也作为其他助手的安装源；两者是「泛用本体 + 工具适配层」关系。

## 本机部署

维护者本机**当前（2026-12-22）**在 `/etc/nixos/flake.nix` 使用**本地 git+file 引用**：

```nix
nixkits.url = "git+file:///home/kix/NixKits";
```

这是 2026-11-27 因 GitHub token 缺 `workflow` scope 而临时切换的（`/etc/nixos` 注释记有换回步骤）；正常/可复现状态应为 GitHub 引用 `github:Kihara777/NixKits`。换回只需改回该行并 `nix flake update nixkits`。

- **若用 GitHub 引用**：先推送、再 `nix flake update nixkits`（本地提交不推就锁不到）。
- **若用本地 git+file（当前）**：先 `git commit`（只读已提交的跟踪文件；未提交改动不会进构建），再 `nix flake update nixkits`；不需要 push。
- **2026-10-21 起**：本仓已提交 `flake.lock`，`nix flake update nixkits` 只前移 nixkits rev，不会再顺带拖动 nixpkgs。`llama-cpp-rocm` 的 impure 通道已不在 `/etc/nixos` 输入中（2026-10-28 移除），不要再用 `nixkits-impure` / `nix flake lock --update-input` 旧流程。
- **部署命令**：`nixos apply -y /etc/nixos`（nixos 0.16.1 无 `rebuild` 子命令）；DSH NixOS 模式用 `nixos_apply` 两阶段（`stage=build` 通过才 `stage=switch`）。
- **预设／插件包更新后：先 `systemctl daemon-reload`，再 `systemctl restart dsh`**。`nixos apply` 不重启 dsh（稳定挂载点），而单跑 restart 有时仍执行**上一代**的 pre-start 脚本——它才是把 `cordis.patch.yml` 拷进 `$DSH_HOME` 的那一步，预设根就写在那份文件里，症状为「服务确实重启了、预设还是旧的」。重启后要核对的是**单元引用**，不是文件内容：

  ```bash
  # ① 运行中的单元，其 pre-start 脚本引用哪一份 store 路径
  S=$(systemctl show dsh.service -p ExecStartPre --no-pager \
      | grep -o '/nix/store/[^ ;]*pre-start[^ ;]*' | head -1)
  grep -o '/nix/store/[a-z0-9]*-cordis\.patch\.yml' "$S" | head -1

  # ② 当前配置生成的那一份（主机名按实际替换）
  nix eval --raw /etc/nixos#nixosConfigurations.<主机>.config.systemd.services.dsh.preStart \
    | grep -o '/nix/store/[a-z0-9]*-cordis\.patch\.yml' | head -1
  ```

  两者**相同**即表示 pre-start 已随世代翻新。

  > ⚠️ **不要拿 `$DSH_HOME/profiles/<profile>/cordis.patch.yml` 的「内容」去比对。**
  > dsh 0.2.0 会在启动时**重写**这个文件（实测 2026-10-03：preStart 于 17:33:10 拷入 1747 行，
  > dsh 在 17:33:11 就把它改成 1781 行；此后又变过一次，现为 1785 行）。
  > 落盘的是 **dsh 自己的序列化结果**，与 store 那份本来就不会相等——照内容比对
  > **只会得到假阴性**，把一次成功的部署判成失败。
  >
  > 历史记录仍然有效：gen 570 部署后第一次 restart 仍指向旧路径，daemon-reload 后再 restart 才翻——
  > 所以「先 daemon-reload 再 restart」这条不变，**只是判据从「看文件内容」换成了「看单元引用」**。
- **`nix build --no-link` 产物可能被 GC 立即回收**：需要产物时同调用内复制出 store，或改用带链接的构建。

## 工作流

### 提交与推送

1. **分批提交**：修改内容核验无误后，按逻辑类别分批 `git commit`
2. **跨语言文件整组提交**：`MAINTENANCE.md` 与 `docs/MAINTENANCE.*.md`（同理，各语言的同一份文档页）属**同一个**逻辑类别——把它们拆进不同的提交，会让那个中间提交自己不一致：只带上 ja 时 CI 报
   `entry counts differ across languages: en=369, ja=365, pcn=369, zh=369`（2026-10-05 实测：`db06ab9` 把 ja 的日志文件连同词典改动一起提交，而其余三语还是旧条目数）。
   > ⚠️ **对着工作树跑检查抓不到它**——工作树是一致的，不一致的是「被提交的那一部分」。
   > 两条可行做法：① 这批改动涉及哪几份语言文件，就**一次性 `git add` 全部**，不要按文件分批；
   > ② 推之前对着**该提交的树**验一遍：
   > `git worktree add /tmp/wt HEAD && (cd /tmp/wt && python3 develop/check-maintenance-log.py); git worktree remove /tmp/wt`
3. **推送**：每批提交后立即 `git push`
4. **判据上线时，射程内的文件必须同批修正**：新增一条自检规则（或扩大某条规则的扫描范围）时，它要求改的所有文件必须进**同一个提交**。若其中某个文件正被另一个任务改写，**不要把它排除在外「等对方一起交」**——那会让判据先上线、修正悬空，而**谁的提交都没带上它**：2026-10-05 实测，规则「pcn 不得出现非日文字形」的射程覆盖 `docs/pcn/**`，而 `docs/pcn/godot-ai.md` 挂在在途任务手里，CI 判的是旧内容（`line 7 非日文字形 '擎'`）。两条选择：**同批提交**，或者**先别让那条规则上线**。
   > 要修的文件正被别人改着、又不能覆盖对方的在途工作时，可以**只提交内容、不碰工作树**：
   > ```bash
   > git show HEAD:<path> | <改法> > /tmp/fixed
   > blob=$(git hash-object -w /tmp/fixed)
   > git update-index --cacheinfo 100644,"$blob",<path>   # 工作树原样留着
   > git commit
   > ```
   > 推之前再用 `bash develop/precheck.sh [commit]` 对着**那棵树**验一遍（见上一条）。
5. **`nix flake check`**：代码修改后必须先通过验证再提交

   > **本地钩子是「追加」，CI 是「兜底」。** `develop/install-hooks.sh` 把
   > `core.hooksPath` 指向 `.githooks/`，推之前跑 `develop/precheck.sh`——它对着
   > **要推的那棵树**（临时 worktree）跑全部 **13 项 self-checks**；precheck 实际拆成
   > **14 跑**（10 个 python `check-*.py` + 3 个 node 测试 + `module-eval`，其中
   > `tool-skills-tests` 与 `maintenance-skills-tests` 在 flake 里同属一个 check）。它的唯一增量价值是
   > 把「推之前忘了跑检查」这类**流程失误**挡在本地：2026-10-22/23 连续两次
   > （ja 摘要标记写成 `**摘要**`、pcn 混进假名）都是 CI 先发现的。
   > **兜底永远是 CI**：它不依赖本地是否装过钩子，也不依赖本地 python/node/nix 齐不齐。
   > 临时绕过用 `git push --no-verify`——那等于把判断交给 CI，而不是变成「没问题」。
6. **推 workflow 改动要用仓库所有者账号**：本机默认账号的 OAuth 令牌没有 `workflow` 权限，改 `.github/workflows/` 下任何文件会被 remote 拒（`refusing to allow an OAuth App to create or update workflow … without 'workflow' scope`）。处置：`gh auth switch --user Kihara777` → 推 → 切回（详见 `nixkits-check-updates` 技能）。

### 维护记录

**推送后必须执行**，不允许跳过：

1. 获取本次推送的所有新 commit SHA：`git log --format='%h' origin/main..HEAD`
2. 逐一检查 `MAINTENANCE.md` 中是否已存在（`grep -c $sha MAINTENANCE.md`）
3. 若缺失，按 `write-maintenance-log` 技能补充条目
4. 同步到全部已注册语言版本：按 `write-maintenance-log` 技能第 4 步完整执行（发现语言 → 逐语言翻译 → 写入 → 验证 `grep -c '^## 20' MAINTENANCE.md docs/MAINTENANCE.*.md` 条目数一致）

> 以下类型变更**必须记录**：软件版本更新、错误修复、技能新增/重构、CI/CD 配置变更、文档架构调整。

### 文档同步

- 软件包或技能修改后，**必须**同步更新对应文档
- 补丁或文档修复后，检查相关模块文档是否需要刷新
- 新增内容时，确保 `docs/zh/` 先写 → 再翻译到其他语言

### 泛化与技能更新

对软件包、补丁或文档进行修复后：

1. 总结本次修复的业务逻辑（一句话描述本质）
2. 评估是否存在硬编码内容（数字、路径、特定包名）可以泛化
3. 若修复涉及可复用的模式，将其更新到对应技能中

## 安全边界：不引入外部自动化

**本仓库的所有开发与维护，纯粹由维护者（狐莉）与其代理（小爪）完成。
不引入任何外部的自动化集成。**

这条边界是有意的取舍，不是疏漏：

| 拒绝 | 理由 | 替代做法 |
|------|------|---------|
| 第三方 CI 扫描器（如 `ai-plugin-scanner-action`） | 会在我们的 runner 上**执行**不可审计的第三方代码 | 扫描由外部目录方自行进行；我们主动补全其指出的工程卫生项 |
| Dependabot（含纯配置的 `dependabot.yml`） | 即使它不可执行、只能开 PR、且拿不到 secrets，它仍是**外部自动化集成**，行为不由我们掌控 | **自行实现同等能力**（见下） |

**判据**：需要一项自动化能力时，先问"能否用仓库内已有的工具（`gh`、
`git`、`nix`）自行实现"。可以，就自己写进技能；不可以，就人工执行。

**已有实例**：把第三方 action 固定到 SHA 后，会失去更新通知——这处盲点
**不由 Dependabot 填补**，而是在 `nix-flake-update-check` 技能中自行实现
检查流程（`gh api` 查 tag → 取 commit SHA → 回写并同步注释版本号）。

**代价与接受**：action 的安全更新需要主动跑技能检查，而非自动收到 PR。
我们接受这一代价，换取"仓库内不运行任何外部自动化"的确定性。

## CI

`.github/workflows/check.yml` 在每次 push / PR 时自动执行 `nix flake check`。

> **`llama-cpp-ver` 已不在本仓**（2026-10-21 起）：overlay、模块与那个浮动 URL 输入都迁到了
> `impure` 分支，CI 里「认证取回 + `--override-input`」的两道步骤随之删除。
> 本仓 CI 现在**只用提交的 `flake.lock`**（`check.yml` 与 `build-package.yml` 都不再写 lock，
> 也不再需要那两步）——同一个 commit 在不同时间跑出的是同一套输入，这正是搬走浮动输入的目的。
>
> 历史上那两步存在的原因是：`llama-cpp-ver` 是普通 URL 输入，Nix 不会给这类 fetch 附加
> `access-tokens`，每个 job 各打一次**未认证**请求，共享 runner IP 的 60 次/小时用尽即 403
> （实测红过：`Build ruyi-beta (x86_64)` 2026-10-02、`Build kitsfmt (x86_64)` 2026-10-04）。
> **该教训随输入一起搬到了 `impure` 分支**——那边要自己在 CI 里做认证取回。
>
> `access-tokens` 现在只剩 `github.com` 一项：它管的是 **`github:` 取源**（flake 输入的
> nixpkgs / flake-utils，以及 riscv64 交叉路径里的 `builtins.getFlake github:NixOS/nixpkgs`）。
> `api.github.com` 那条是为已迁走的 URL 输入准备的，一并删除了。

### `nix flake check` 的 13 项自检

仓库的**自检契约**——任一项失败即阻断提交。10 项由 `develop/check-*.py` 实现，
`news-mode-tests` 与 `maintenance-skills-tests` 为 node 行为测试（测试用 `node:test` 编写，
执行时直接 `node <file>`；其中 `maintenance-skills-tests` 依次运行
`maintenance-skills.test.mjs` 与 `tool-skills.test.mjs`），`module-eval` 由 `flake.nix` 内的 Nix 求值实现：

| 检查 | 脚本 | 校验内容 |
|------|------|---------|
| `preset-derivation` | `develop/check-preset-derivation.py` | `nixos-mode` / `news-three-elements` 头部元数据与 order 自洽、`nixos-mode` 不带 `skills/` 副本、上游 standard 插件 id 快照与当前安装一致（狐莉正文是构建期由 `overlay.yml` 派生，仓库无可比成品） |
| `preset-bundle` | `develop/check-preset-bundle.py` | `news-three-elements` 的包内技能快照与仓库 `skills/news-three-elements/` **逐字节一致** |
| `workflow-coverage` | `develop/check-workflows.py` | 每个包都有 `build-<包>-<架构>.yml`（例外须在脚本内登记；**文件名必须以 `.yml` 结尾**——2026-10-05 写反证用例时发现，只判前缀会把 `build-x-….yml.disabled` 这种「禁用了但文件还在」也算成覆盖） |
| `doc-links` | `develop/check-doc-links.py` | 文档相对链接可达 + 语言切换器四语齐全（**`docs/` 下必须存在，且在全文里查找**；其余文件只看文件头） |
| `doc-versions` | `develop/check-doc-versions.py` | `docs/<lang>/<pkg>.md` 的版本行与包定义一致（含多通道表；例外在 `EXEMPT` 登记） |
| `doc-counts` | `develop/check-doc-counts.py` | 文档里**能从源机械读出的计数**必须与源一致：`docs/<lang>/skills/translate-pseudocn.md` 声明的词典条数 == `dictionary.md` 表数据行数；`AGENTS.md` 声明的自检项数 == `flake.nix` 的 `checks` 条目数（2026-10-05 两次实测：补一条词典映射、加一项检查，两处数字当场过期，而当时没有任何检查看得见它们） |
| `maintenance-log` | `develop/check-maintenance-log.py` | 四语条目数一致、时间戳精确到秒、commit SHA 去重、pcn 无假名、**结构对等**（每条目的提交 SHA 集合四语须与 zh 一致——只看总量会漏掉「某条目在某译文里整张表都没了」，2026-10-03 实测漏过一次）、**摘要标记须是本语的**（zh/pcn `**摘要**`、en `**Summary**`、ja `**概要**`；2026-10-03 实测漏过 80 条 ja + 59 条 pcn 的未译副本）、**zh 摘要 ≤ 400 字符**（2026-10-05 全量重写后钉住：规范里写成「目标」时，实测一轮就有 21 条交上来 420–721 字符而**没有一条算违规**；译文刻意不设长度门槛，按密度匹配倍率判）、**摘要一律清单式**（每条摘要至少 1 个 `- ` 项——2026-10-05 起从「散文或清单都行」改为只此一种：散文段落没法一眼数清改了几件事，单件事的条目也写成单行清单）、**项数四语相等**（少一项是漏译、多一项是加料）、**说明块只有一行且标记为本语**（历史上出现过 `**注**` 与 `**Note**`）、**pcn 正文不得出现非日文字形**（判据是 `shift_jis` 编码探针即 JIS X 0208；2026-10-05 实测现库有 28 种 / 73 处，如 `值`/`戶`/`额`/`锚`——「pcn 是日文剥离假名」这条定义此前只能靠人眼看）、**en 摘要不得是中文原稿**（未译副本：反引号外汉字数 ≥ 20 且占非空白字符 > 30%；阈值按 367 条实测标定，现库 0 误报，抓得住 67% 的整段副本） |
| `news-mode-tests` | `packages/dsh-preset-news-three-elements/tests/mode.test.mjs` | 新闻三要素模式插件的**行为测试**（node，非 python） |
| `session-sources` | `develop/check-session-sources.py` | 预设插件**写进会话**的消息来源不得用 v3 的旧形状 `kind: "plugin"`——dsh 0.2.0 的 v4 准入只拒这一个字面量，症状是整个 session「本机运行失败」（2026-10-03 实测：掌灯模式开局对账每开一个新会话崩一次，事故经过见 Kitsunome 的 `journal/2026-10-04.md`）。正确形状 `kind: "plugin:<插件名>"` |
| `skill-registry` | `develop/check-skill-registry.py` | `skills/` 下每个技能**必须有归属**：被默认注册（`maintenance-skills.js` 遍历 `skills-embedded/` 且不在 `EXCLUDED` 排除表）、被 `.nix` 的 `nixosModeSkills` 列表项收录、命中 `translate-*` 自动发现、或写进脚本的 `NOT_INJECTED` **并写明理由**；内嵌工具适配层由 `lib/tool-skills.js` 的 `TOOL_SKILLS` 单独覆盖。来历：2026-10-12 发现两个 `*-package-upstream` 技能在 `skills/` 里躺了两天、四语文档页与 README 行都齐，**却从没被注册过**——任何 session 都加载不到 |
| `self-tests` | `develop/check-selftests.py` | **每个自检都必须能被「已知的坏输入」撞响**：把仓库拷进临时树 → 先跑一遍（对照，必须通过）→ 注入一处已知坏输入 → 再跑（必须失败且输出含预期片段）。来历是 2026-10-05 一天里出现三次「判据静默失灵而仍报绿」（验收脚本的正则让 en/ja 永远匹配不到；「目标 ≤ 400」不是判据；解析在空行处截断让清单掉出预算）——**判据还在跑、还在打印通过，但已经不管那件事了**。写这套用例时它立刻抓出一个真洞（见上表 `workflow-coverage`） |
| `maintenance-skills-tests` | `packages/dsh-nixos-shell/tests/{maintenance-skills,tool-skills}.test.mjs` | 维护技能注入与工具适配层技能的行为测试（node，直接 `node <file>`）：技能目录**不可读**、缺 `SKILL.md`、`TOOL_SKILLS` 缺项/name 不符/出现未登记目录时都必须抛错，不静默降级；测试用 `options.root` 注入坏输入，不依赖构建期生成的 `skills-embedded/` |
| `module-eval` | `flake.nix` 的 `checks.module-eval` | 每个 `nixosModules.*` 都要在**最小配置**下求值到 toplevel `drvPath`（不构建）。新增模块必须在 `fixtures` 里登记，`uncovered` 会拦下漏登记；`comfyui` 因依赖外部 flake `comfyui-nix` 提供的 `services.comfyui` 而登记在 `uncoveredAllowed`（附具体理由）。来历：2026-10-21 实测 obs 模块引用 nixpkgs 尚不存在的属性，仓库全绿而 `nixos apply` 才炸 |

> 各脚本可**单独本地运行**（`python3 develop/check-doc-links.py`），便于快速定位而不必
> 跑完整的 `nix flake check`。上表各项的当前规模随仓库演进，以脚本实跑输出为准——
> 不要在文档中硬编码数量：`check-doc-counts` 会校验部分机械可读计数（词典条数、AGENTS 自检项数、
> flake 清单注释），其余计数仍以实跑为准。

构建由独立的 `build-<包>-<架构>.yml` workflow 完成：每个 workflow 调用共享的可复用 workflow `build-package.yml`，构建后经 `cachix-action` 推送到 Cachix 二进制缓存。覆盖情况以实际 workflow 文件为准（**riscv64 的取舍看「能不能建」，不是「有没有 workflow」**：`blender-mcp` 与 `obs-bilibili-stream` 无 riscv64 构建，原因是**主依赖在 nixpkgs 里没声明该架构**——`blender` 5.2.2 的 `meta.platforms` 只有 `aarch64-darwin`/`aarch64-linux`/`x86_64-linux`、`obs-studio` 32.2.2 只有 `x86_64-linux`/`i686-linux`/`aarch64-linux`，求值阶段就 `Refusing to evaluate package …`，绕不过去；**判据是 `pkgs.<dep>.meta.platforms`，不是编译报错**。`godot-ai` 与 `dsh` 于 2026-10-26 各补上 x86_64 / aarch64 两个 workflow——前者在 `EXEMPT` 里的理由写的是「受上游依赖限制（详见 AGENTS.md）」，但那段里并没有这条内容；后者写的是「随上游发布，无独立构建矩阵」，而 `nix build .#dsh` 实测可构建。**两条豁免都不是「建不了」，而是「没建」**。`dsh-alpha` 仍豁免，理由是薄包装（只覆盖 version / npmDepsHash / lockFile，构建逻辑与 dsh 完全相同）。CI 状态徽章由 `ci-summary.yml` 生成（`gh-pages/ci-status.json`），触发条件为 push / 每小时 / 手动。

#### 架构差异与「产物能不能跑」

- **riscv64 走交叉构建**：workflow 里 `riscv64-cross: true`，骨架执行
  `pkgsCross.riscv64.callPackage <包文件> { }`。若某包在 riscv64 上需要**另一个构建文件**
  （上游没有该架构的预编译，改为源码构建），登记在 `build-package.yml` 的
  「Resolve the package file」那张表里（先例：`codewhale` → `codewhale-src.nix`）。
  **能建就建，别急着摘**——`opencode-telegram` 2026-10-03 由「摘掉」改回「建」就是实例。
- **`smoke-test: true` 会在构建后真的跑一遍产物**：脚本放
  `develop/qemu-smoke-tests/<包名>.sh`（本地与 CI **同一份**，自带反证）。跨架构时 CI 装
  `qemu-user-static` 并**断言 binfmt 处理器已注册**——没注册就失败，绝不静默跳过；
  开了开关却没有脚本，同样判失败（「测试缺失即失败」）。
- **为什么必须有这一步**：2026-10-03 查明 `opencode-telegram` 的 riscv64 job
  **长期靠 Cachix 缓存「成功」**——日志里一行构建都没有，取的是上一个版本（0.25.3）的产物；
  而它一旦真去构建，又会因两个原生模块没有 riscv64 绑定而「构建成功、一启动就抛」。
  **构建成功 ≠ 产物能跑**；判据得是跑起来。

> **⚠️ `ci-summary` 必须按 `head_sha` 过滤（竞态陷阱）**：该 workflow 由 push 触发，
> 会在**同一轮 push 的构建尚未完成时**启动。若不加 `head_sha` 过滤，某些 workflow 的
> "最新已完成运行"仍是**上一轮 push 的旧失败运行** → 徽章短暂误报 `failing`，待下一轮
> 才恢复。实测 09-18 ~ 09-21 徽章反复 `failing → passing` 成对出现（间隔 1~2 分钟），
> 而**当时所有构建实际全绿**。已改为只统计当前 commit 的运行；本轮未完成的 workflow
> 在统计中不出现，由其完成后触发的下一次 `ci-summary` 补上。
>
> 另两点：`curl` 必须带 `--fail`——否则 403 限流返回的 JSON 错误体让 jq 取不到
> `workflow_runs`，`FAILED` 为空 → **静默判为 passing**（假绿，比误报 failing 更危险）；
> 请求失败时**保留现有徽章并退出非零**，不要写入一个错误的颜色。

## 二进制缓存

CI 自动构建支持的架构组合并推送到 Cachix。`nixkits-check-updates` 技能执行后，确认 CI 通过即可，无需本地额外操作。