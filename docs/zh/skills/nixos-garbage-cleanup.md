# nixos-garbage-cleanup (Skill)

中文 | [English](../../en/skills/nixos-garbage-cleanup.md) | [日本語](../../ja/skills/nixos-garbage-cleanup.md)  | [偽中国語](../../pcn/skills/nixos-garbage-cleanup.md)

> NixOS 磁盘垃圾清理的交互式技能。默认关键词「垃圾清理」走「只读盘点 → 交互式多选 → 二次确认 → 执行 → 详尽报告」；`dey-run` 关键词走只读预演，不删除任何东西。

## 基本信息

| 项目 | 值 |
|------|-----|
| 类型 | Coding Agent Skill |
| 路径 | `skills/nixos-garbage-cleanup/SKILL.md` |
| 注入 | `packages/dsh-nixos-shell.nix` 的 `nixosModeSkills`（构建期同捆进 `presets/nixos-mode/skills-nixos/`，NixOS模式 / 维护模式 / 狐莉模式共用） |
| 默认入口关键词 | `垃圾清理`、`清理垃圾`、`磁盘清理`、`清理磁盘`、`清理空间`、`磁盘满了` |
| dey-run 入口关键词 | 默认关键词前加「模拟」「只读」「测试」（如 `模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`）；或 `dey-run`（别名 `dry-run`、`垃圾清理 dey-run`） |

## 功能

- **只读盘点先行**：`df`/`du`、journal 用量、Nix store 闭包与世代、回收站、缓存、下载、项目生成物
- **关键操作前交互式提问**：用 `ask_user_question` 多选清理范围（每项含路径、预计释放、风险），再列出确切路径/命令做二次确认；未选的一律不动
- **dey-run 预演模式**：只盘点、列选项与预计释放量，输出预演报告；不运行删除、vacuum、GC 或任何修改（`nix-collect-garbage --dry-run` 也不是严格只读，预演禁止调用）
- **安全边界**：路径校验与根目录约束、不跟随 symlink、不删源码/材料/未选项；Nix 世代删除与 GC 的区别写清楚（`nix store optimise` 仅去重；`nixos generation delete --all -y` 丢回滚点且需 root，删后必须 GC 才释放空间）
- **详尽执行报告**：前后 `df`/inode、逐项清理前/释放/结果/验证、保留与未选项、风险与失败、命令与退出码、后续建议

## 使用

| 场景 | 触发 |
|------|------|
| 交互式清理 | 用户说「垃圾清理」「磁盘满了」「清理空间」等 |
| 只读预演 | 用户说 `模拟垃圾清理` / `只读清理空间` / `测试磁盘清理`，或 `dey-run`（`dry-run`） |
| Nix 空间排查 | 需要看 store 闭包、世代、不可达路径与 GC 预估 |
| 清理后审计 | 需要清理范围、释放量与保留项的执行报告 |
