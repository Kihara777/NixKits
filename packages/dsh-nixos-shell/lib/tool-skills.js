/**
 * nixos-tool-skills —— 为 dsh-nixos-shell 的每个自有工具提供内嵌「工具适配层」技能。
 *
 * 本体知识仍由仓库 `skills/` 的泛用技能照常分发；这里只提供：
 *   `tool-skills/<skill>/SKILL.md`（包装在插件包内，随包发布）
 * 并在 apply 时用 `ctx.skills.register` 注入当前会话，告诉模型「这些工具该怎么驱动、
 * 参数/边界/反例是什么、本体知识该去加载哪个泛用技能」。
 *
 * 当前覆盖的工具（缺一不可；缺少任一 SKILL.md 或解析失败都会直接抛错，不静默降级）：
 *   nixos_shell  → nixos-shell
 *   nixos_cli    → nixos-cli
 *   nixos_apply  → nixos-apply
 *
 * @module nixos-tool-skills
 */
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { fileURLToPath } from "node:url";

export const name = "nixos-tool-skills";
export const inject = ["skills"];

/** 工具 → 内嵌适配技能目录名；这里的每个条目都必须有 SKILL.md。 */
export const TOOL_SKILLS = Object.freeze({
  nixos_shell: "nixos-shell",
  nixos_cli: "nixos-cli",
  nixos_apply: "nixos-apply",
});

function parseSkillDocument(text) {
  const normalized = text.replace(/^\uFEFF/, "");
  if (!normalized.startsWith("---\n")) return { metadata: {}, content: normalized.trim() };
  const end = normalized.indexOf("\n---", 4);
  if (end < 0) throw new Error("SKILL.md frontmatter 没有结束的 ---");
  const front = normalized.slice(4, end);
  const body = normalized.slice(end + 4).replace(/^\r?\n/, "").trim();
  const metadata = {};
  for (const line of front.split(/\r?\n/)) {
    if (line.trim() === "" || line.trimStart().startsWith("#")) continue;
    const i = line.indexOf(":");
    if (i < 0) continue;
    const key = line.slice(0, i).trim();
    let value = line.slice(i + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) || (value.startsWith("'") && value.endsWith("'"))) {
      value = value.slice(1, -1);
    }
    metadata[key] = value;
  }
  return { metadata, content: body };
}

/**
 * 注册全部工具适配技能。选项 `root` 仅用于测试注入替代技能目录。
 * @param ctx - context carrying the `skills` registry.
 * @param options - `{ root?: string }`.
 */
export function apply(ctx, options = {}) {
  const root = options.root ?? fileURLToPath(new URL("../tool-skills/", import.meta.url));
  let entries;
  try {
    entries = readdirSync(root);
  } catch (err) {
    throw new Error(
      `nixos-tool-skills: 技能目录不可读（${root}）：${err instanceof Error ? err.message : String(err)}\n` +
        "拒绝以「工具适配技能未加载」的状态继续。",
    );
  }

  const problems = [];
  const expected = new Set(Object.values(TOOL_SKILLS));
  for (const [tool, skillId] of Object.entries(TOOL_SKILLS)) {
    const file = `${root}/${skillId}/SKILL.md`;
    if (!existsSync(file)) {
      problems.push(`${tool}: 缺少工具适配技能 ${skillId}/SKILL.md（${file}）`);
      continue;
    }
    try {
      if (!statSync(`${root}/${skillId}`).isDirectory()) {
        problems.push(`${tool}: ${skillId} 不是目录`);
        continue;
      }
    } catch (err) {
      problems.push(`${tool}: ${err instanceof Error ? err.message : String(err)}`);
      continue;
    }
    let metadata;
    let content;
    try {
      ({ metadata, content } = parseSkillDocument(readFileSync(file, "utf8")));
    } catch (err) {
      problems.push(`${skillId}: 解析失败（${err instanceof Error ? err.message : String(err)}）`);
      continue;
    }
    const skillName = String(metadata.name ?? "");
    const description = String(metadata.description ?? "");
    if (skillName !== skillId) {
      problems.push(`${skillId}: frontmatter name 应为 ${skillId}，实际是 ${JSON.stringify(skillName)}`);
      continue;
    }
    if (description === "") {
      problems.push(`${skillId}: 缺少 description`);
      continue;
    }
    if (content === "") {
      problems.push(`${skillId}: 正文为空`);
      continue;
    }
    ctx.skills.register({
      name: skillName,
      description,
      content,
      source: "runtime",
      provider: "dsh-nixos-shell/tool-skills",
      metadata,
      resourceBase: { kind: "directory", path: `${root}/${skillId}` },
    });
  }

  // 目录里多出来的技能目录不在 TOOL_SKILLS 里：记录下来不算错？不能静默——
  // 说明工具清单和技能清单漂了。只允许普通文件（README.md）存在。
  for (const entry of entries) {
    let isDir = false;
    try { isDir = statSync(`${root}/${entry}`).isDirectory(); } catch { /* skip */ }
    if (isDir && !expected.has(entry)) {
      problems.push(`存在未登记为工具适配技能的目录：${entry}（TOOL_SKILLS 未覆盖）`);
    }
  }

  if (problems.length > 0) {
    throw new Error(
      `nixos-tool-skills: ${problems.length} 个工具适配技能无法加载（不静默跳过）：\n` +
        problems.map((p) => `  - ${p}`).join("\n"),
    );
  }
}
