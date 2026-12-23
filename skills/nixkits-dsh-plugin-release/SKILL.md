---
name: nixkits-dsh-plugin-release
description: NixKits 的 DSH 插件发布审计（只读）——核对插件仓库、测试与无障碍报告、npm 制品、GitHub Release、tag/release 分支、NixKits stable/unstable 包、插件索引与本地部署是否真的指向同一版；输出可发/不可发结论与阻塞项。写操作（发布、改 tag、推送、重建）不在本层，由维护者私有发布适配层在明确授权后执行。
---

# NixKits 的 DSH 插件发布审计

本技能回答一个问题：**这个 DSH 插件现在能不能发？** 只读，不改任何东西。
实际发布（npm publish、GitHub Release、tag/release 分支改写、NixKits 同步、本地重建）
属于维护者的私有发布适配层，不在公开层。

依据来自 2026-12 发布 `@kihara777/dsh-api-balance`（`0.3.0-rc.4.1` → `0.3.0-rc.4.2`）
时真实踩过的坑。**每一条判据后面都跟着翻脸条件**：说得出口，才算判据。

## 0. 边界：只读，到「可发 / 不可发」为止

允许：`git fetch` / `git log` / `git diff` / `git rev-parse` / `git ls-remote`、
`npm view` / `npm pack` / `npm publish --dry-run` / 临时目录里的 `npm install`、
`gh release view` / `gh issue list` / `gh run list`、`curl`、`nix build`（不激活）、
`nix hash file`、读文件、跑测试与审计脚本。

**不做**：不改文件、不 commit / push、不建/改 tag 或分支、不 npm publish、不建/编辑
GitHub Release、不改 NixKits 包/索引/文档、不 rebuild/restart、不关 issue。
结论之后如果用户要求执行，转私有发布适配层。

## 1. 先量现状，别信记忆

开工先跑：

```bash
git fetch origin --tags
git status --porcelain
git rev-parse --short HEAD origin/main
git log --oneline <上一版tag>..HEAD
git diff --stat <上一版tag>..HEAD
```

判据：
- 工作树必须干净；有未提交改动 → 先记作阻塞，别把工作树里的东西当成已发布。
- `HEAD` 与 `origin/main` 一致；不一致（并行会话刚推/还没推）时以远端为准重新读。
- **列出上一版 tag 之后的全部提交**；不要凭摘要猜「这版只改了文档」。

## 2. 发布就绪度清单

### 2.1 版本与包元数据

```bash
node -e 'const p=require("./package.json"); console.log({version:p.version, engines:p.engines, peerDependencies:p.peerDependencies, scripts:p.scripts})'
node -e 'const l=require("./package-lock.json"); console.log(l.version, l.packages[""].version)'
```

- `package.json`、`package-lock.json`、README / 四语文档里的版本引用一致。
- `engines.dsh` 与 `peerDependencies` 的兼容范围合理；peer 由宿主提供，不要重复打包。
- 新版本号只在**决定发布时**才 bump；只读审计时若发现版本还是上一版，记录为「待发布步骤」。

### 2.2 测试、无障碍与打包

```bash
npm test
npm run audit:wcag            # 若 UI/文案有改动，必须重跑；报告哈希要匹配当前源码
npm pack --pack-destination /tmp/<dir>
npm publish --dry-run --access public --tag latest
npm audit --omit=dev
```

- 测试数字与文档里的自述一致（如 README/AGENTS 写了「117 项」）。
- WCAG 报告与当前源码哈希一致；只改文案也要重跑，否则测试会红。
- `npm pack` 与 `publish --dry-run` 成功；把 tarball 装进**临时目录**做一次默认安装，
  确认没有 peer 警告。
- 记录 tarball 大小、文件数、shasum、integrity，供后续对照。

### 2.3 tag 与 release 分支（最容易翻车的一格）

```bash
git show -s --format='%H %ci %s' <tag>^{}
git rev-parse <tag>^{} release/<tag>
git ls-remote --tags origin '<tag>*'
git ls-remote --heads origin 'release/<tag>'
```

**判据**：
- annotated tag 的**解引用提交**和 `release/<tag>` 必须等于计划发布的那个提交。
- tag 不允许停在「版本号 bump / 截图更新」的旧提交而后面的修复没进去。
- 翻脸条件：`git log <tag>..HEAD` 非空，且其中包含功能修复或用户可见修正 →
  **阻塞发布**，先移动 tag/分支（由有写权限的层按批准执行），再重新审计。
- 不要用 `--force` 盲改历史；强制更新必须用带期望旧值的 `--force-with-lease`，
  远端变了就拒绝（这一条在私有层执行）。

### 2.4 文档、描述与事实核对

- 中/英/日/伪中国语（DSH 插件至少三语，NixKits 页四语）的版本号、安装命令、截图页一致。
- 公开描述里**不得出现私有本地内容**（私有音色名、个人路径、私有语音 id 等）。
- 平台/服务描述保持中性：外部服务只是配置文件 / 环境变量指向的东西，不要写成某个
  发行版专属模式；哪一系统只是「能生成同一份配置」的便利工具。
- 验证记录与声明范围一致：CPU 验证不能写成 GPU 验证；容器级不能写成完整 UI 级。
- 新增/变更的安装路径（npm、GitHub、NixKits、插件索引）在文档里有明确指引。
- 维护日志与四语条目数一致；每个用户可见改动有对应的变更说明。
- 相关问题（issue）中仍有未处理项时，在报告里列出「为什么不阻塞」。

### 2.5 NixKits 侧（发布前审计，不改文件）

只读核对，记录当前值：

```bash
grep -n 'version =\|url =\|hash =' packages/<pkg>.nix
grep -n 'rev =\|version =\|hash =' packages/<pkg>-unstable.nix
node -e 'const j=require("./site/index.json"); console.log(j.plugins.find(p=>p.name==="<pkg>"))'
```

- 稳定包：版本 / URL / hash 应锁到**registry 上已发布**的 tarball（未发布前必然还是旧版，
  记录为「发布后待同步」，不是当前阻塞，除非目标只是内部测试）。
- 不稳定包：`rev` 应跟到最新 `main`（否则说明跟随链条断了）。
- `site/index.json`：版本与 `publishTimestamp` 应反映最近一次 registry 发布；发布后还应核对
  gh-pages 工作流与线上 `index.json`（raw 与 Pages 都要看，Pages 有传播延迟）。
- 四语文档（README / 技能 / 包页）的稳定版引用一致。

### 2.6 外部通道状态

```bash
npm view <pkg> dist-tags --json
npm view <pkg>@<version> version dist.shasum dist.integrity 2>&1 | head -3
gh release list --repo <owner>/<repo> --limit 5
gh issue list --repo <owner>/<repo> --state all --limit 10
```

- npm `dist-tags` 的 `latest` 是否就是目标版本；目标版本是否已存在（防重复发布）。
- GitHub Release 是否已存在、是正式还是 Pre-release、资产是否齐全。
- 发布后应重新下载 registry tarball（不是本地 pack 的），核对 shasum/integrity 与
  Nix `nix hash file --type sha256 --base64`（NixKits 稳定包 hash 必须以 registry 制品为准）。

### 2.7 本地部署证据（若声称「已上线」）

- `/etc/nixos` 的锁是否指向包含该版本的 NixKits 提交；
- `nixos_apply` 的激活状态文件末行 `done … exit=0`、`nixos_cli generations` 当前代；
- **`systemctl show dsh -p ExecMainStartTimestamp` 必须晚于改动/激活时间**，
  `/run/dsh/current` 指向新 store，运行中的插件 `package.json` 版本正确；
- 只说「rebuild 成功」不够：要看跑着的那一份。

### 2.8 验证证据与遗留限制

- 测试 / WCAG / 打包 / 安装 的结果有数字和命令，不是「我跑过了」。
- Breeze 等外部服务的验证写清范围（CPU/GPU、容器/真机、控制器/二进制、是否走 UI）。
- 已知限制、未验项、仍开着的 issue 必须在报告中单列，不能藏。

## 3. 输出：发布审计报告（只读）

```markdown
## 发布审计：<pkg> <version>

**结论**：可发 / 不可发 / 可发但有条件（列出）

### 证据
| 检查 | 结果 | 证据 |
|---|---|---|
| 仓库状态 | clean / 落后/领先 | ... |
| 测试 | N 项通过 / 失败 | ... |
| WCAG | N 状态 0 违规 / 报告哈希 | ... |
| 打包 | 文件数 / 大小 / shasum | ... |
| tag/release 分支 | 指向 / 落后 N 提交 | ... |
| npm dist-tags | ... | ... |
| GitHub Release | ... | ... |
| NixKits 稳定/不稳定/索引 | ... | ... |

### 阻塞项（必须发布前解决）
- ...

### 非阻塞建议
- ...

### 需要用户拍板的问题（只提问，不执行）
- 发不发、版本号、tag/分支是否重指、npm tag / 2FA、Release 正式/预发布、NixKits/本地是否同步、issue 是否关闭

### 发布后的翻脸条件
- 例如：tag 仍落后 HEAD；WCAG 报告哈希不匹配；NixKits 稳定包 hash 取自本地 pack；dsh 进程启动时间早于激活
```

**停在报告，不执行。** 私有发布适配层拿到「可发」结论与用户批准后才会动手。

## 4. 常见反例（见到就红）

- 测试全绿，但 tag 停在上一个版本提交，后续修复没进制品。
- WCAG 报告存在，但源码改过、报告哈希不匹配。
- 只看了 npm `latest`，没看 `dist-tags` / 目标版本是否已存在。
- 用本地 `npm pack` 的 hash 去锁 NixKits 稳定包（必须以 registry 制品为准）。
- 说「文档同步了」却没有核对四语条目数 / 版本引用。
- 把私有本地内容写进公开描述。
- 把「CPU 验证」说成「GPU 验证」；把「容器级」说成「完整 UI 验证」。
- 本地「rebuild 成功」但 `ExecMainStartTimestamp` 仍是旧的。
- 看到 `npm whoami` 401 / publish 404 就以为包不存在；实际可能是登录态过期。
- 在 registry 仍在传播时反复重试 publish。

## 5. 与公开层 / 私有层的关系

- 本技能：公开、只读审计，装在 NixKits 的 `skills/` 树里，狐莉模式默认加载
  （`maintenance-skills` 按排除表自动注册）。
- 实际发布流程、交互式提问与发布报告模板在维护者的私有发布适配层（不随本仓库分发）。
- 公开层不包含任何写操作；需要发布时，把本报告的结论与阻塞项交给私有层执行。
