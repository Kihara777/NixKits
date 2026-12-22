// tool-skills 的行为测试：每个自有工具都必须有适配层技能，失败必须抛，不能静默降级。
import assert from "node:assert/strict";
import { mkdtempSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";

import { apply, TOOL_SKILLS } from "../lib/tool-skills.js";

function fakeCtx() {
  const registered = [];
  return { registered, skills: { register: (skill) => registered.push(skill) } };
}

function writeSkill(root, id, { name = id, description = `tool adapter ${id}` } = {}) {
  mkdirSync(join(root, id), { recursive: true });
  writeFileSync(
    join(root, id, "SKILL.md"),
    `---\nname: ${name}\ndescription: ${description}\n---\n\n# ${id}\n\n见泛用技能 nixos-modern-cli 与 nixos-garbage-cleanup。\n`,
    "utf8",
  );
}

test("正常包：为三个工具注册三份适配技能，且都指向泛用技能", () => {
  const ctx = fakeCtx();
  apply(ctx);
  const names = ctx.registered.map((skill) => skill.name).sort();
  assert.deepEqual(names, ["nixos-apply", "nixos-cli", "nixos-shell"]);
  for (const skill of ctx.registered) {
    assert.equal(skill.source, "runtime");
    assert.equal(skill.provider, "dsh-nixos-shell/tool-skills");
    assert.match(skill.content, /nixos-modern-cli/);
    assert.equal(skill.resourceBase?.kind, "directory");
  }
  assert.equal(typeof TOOL_SKILLS.nixos_shell, "string");
  assert.equal(typeof TOOL_SKILLS.nixos_cli, "string");
  assert.equal(typeof TOOL_SKILLS.nixos_apply, "string");
});

test("坏输入：缺少任一工具的 SKILL.md → 抛错（不静默跳过）", () => {
  const root = mkdtempSync(join(tmpdir(), "tool-skills-missing-"));
  try {
    writeSkill(root, "nixos-shell");
    writeSkill(root, "nixos-cli");
    const ctx = fakeCtx();
    assert.throws(() => apply(ctx, { root }), /nixos_apply: 缺少工具适配技能 nixos-apply/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("坏输入：技能目录不存在 / 多出未登记目录 / name 不符 → 抛错", () => {
  assert.throws(() => apply(fakeCtx(), { root: join(tmpdir(), "tool-skills-nope-xyz") }), /技能目录不可读/);

  const root = mkdtempSync(join(tmpdir(), "tool-skills-extra-"));
  try {
    writeSkill(root, "nixos-shell");
    writeSkill(root, "nixos-cli");
    writeSkill(root, "nixos-apply");
    writeSkill(root, "stray-tool");
    assert.throws(() => apply(fakeCtx(), { root }), /未登记为工具适配技能/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }

  const root2 = mkdtempSync(join(tmpdir(), "tool-skills-name-"));
  try {
    writeSkill(root2, "nixos-shell");
    writeSkill(root2, "nixos-cli");
    writeSkill(root2, "nixos-apply", { name: "wrong-name" });
    assert.throws(() => apply(fakeCtx(), { root: root2 }), /frontmatter name 应为 nixos-apply/);
  } finally {
    rmSync(root2, { recursive: true, force: true });
  }
});
