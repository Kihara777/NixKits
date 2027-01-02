#!/usr/bin/env python3
"""构建 workflow 覆盖检查。

每个 `packages/*.nix` 都应当至少有一个 `build-<包名>-*.yml` workflow，否则新包
悄悄失去 CI 与二进制缓存——本仓库唯一一次「新增包忘了加 workflow」就是这么发生的。

例外必须显式登记（包名 → 理由），不允许静默跳过。

挂入 `nix flake check`（checks.workflow-coverage），CI 每次 push 执行。
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACKAGES = os.path.join(ROOT, "packages")
WORKFLOWS = os.path.join(ROOT, ".github", "workflows")

# 包名 → 为何没有独立构建 workflow。
EXEMPT = {
    "dsh-alpha": (
        "薄包装：只覆盖 version / npmDepsHash / lockFile，构建逻辑与 dsh 完全相同，"
        "由 dsh 的 workflow 覆盖该逻辑；alpha 通道的版本差异在本地验证"
    ),
    "dsh-nixos-shell-stable": "不是独立包：dsh-nixos-shell.nix 的钉-rev 变体（同一 npm 依赖树、同一构建脚本，只换 presets 数据），由 dsh-nixos-shell 的 workflow 覆盖主构建",
    "codewhale-src": "不是独立包，而是 codewhale.nix 在 riscv64 上的源构建分支",
    "cn2an": "内部依赖：Kokoro 中文前端的 cn2an，未导出到 flake packages，由使用它的包覆盖",
    "proces": "内部依赖：cn2an 的唯一依赖，未导出到 flake packages，由使用它的包覆盖",
}


def package_names() -> list:
    names = []
    for name in sorted(os.listdir(PACKAGES)):
        if not name.endswith(".nix"):
            continue
        names.append(name[: -len(".nix")])
    return names


def main() -> None:
    workflows = os.listdir(WORKFLOWS) if os.path.isdir(WORKFLOWS) else []
    missing = []
    for package in package_names():
        if package in EXEMPT:
            continue
        # 必须真的是一份 workflow：只判前缀会把 `build-x-….yml.disabled` 这类
        # 「禁用了但文件还在」也算成覆盖（2026-10-05 写反证用例时实测到）。
        expected = [name for name in workflows
                    if name.startswith(f"build-{package}-") and name.endswith(".yml")]
        if not expected:
            missing.append(package)
    for package in missing:
        print(
            f"workflow-coverage: packages/{package}.nix has no build-{package}-*.yml workflow",
            file=sys.stderr,
        )
    if missing:
        sys.exit(1)

    covered = [package for package in package_names() if package not in EXEMPT]
    print(
        f"workflow-coverage: {len(covered)} packages covered, "
        f"{len(EXEMPT)} exempt ({', '.join(sorted(EXEMPT))})"
    )


if __name__ == "__main__":
    main()
