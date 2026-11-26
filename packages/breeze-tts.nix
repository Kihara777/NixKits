{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  vulkan-loader,
}:

# Breeze-TTS-2.cpp —— 双语（英/中）TTS 运行时，Vulkan 后端，带声音克隆。
#
# ## 为什么打预编译而不是从源码编
#
# 上游是 CMake + ggml + Vulkan，从源码构建要拉整套 Vulkan SDK（shaderc / glslang /
# spirv-tools），在这台 UMA 机器上编一次是十几分钟到半小时级；而官方 release
# 就是为 `linux-x64-vulkan` 编好的，**同一个构建脚本在 GitHub Actions 上产出的**。
#
# 判据是产物本身：`ldd` 只有 `libvulkan.so.1 => not found` 一条，其余
# （libm/libc）由 stdenv 解析——也就是说 `autoPatchelfHook` + `vulkan-loader`
# 就够，不需要 `stdenv.cc.cc.lib` 之类的东西。**实测过再写的，不是猜的。**
#
# ## 为什么模型不在这个包里
#
# GGUF q8_0 是 3.4 GB。塞进 store 会让每次 `nixos-rebuild` 的闭包多一份、
# `nix store gc` 之后重下 3.4 GB，而模型文件本身**不随二进制版本走**：
# 0.1.7 的二进制换 0.1.8 了，模型往往还是同一个。
# 所以模型是**独立的 fetchurl 派生**（见 `breeze-tts-model.nix`），
# 由 NixOS 模块按需引用——"构建时自动下载"仍然成立，只是下载发生在模型那个
# derivation 上，不是这个包上。
stdenv.mkDerivation (finalAttrs: {
  pname = "breeze-tts";
  version = "0.1.7";

  src = fetchurl {
    url = "https://github.com/HoppouAI/Breeze-TTS-2.cpp/releases/download/v${finalAttrs.version}/breeze-tts-2-v${finalAttrs.version}-linux-x64-vulkan.tar.gz";
    hash = "sha256-+v3nEO7pGQmgmrkKNsDTHIandCoIgljlxJ1Q4dhJ83Y=";
  };

  # **不要开 `__structuredAttrs`**：本包不涉及交叉编译（那是本仓 `codewhale-src`
  # 刻意不开的理由），但这里也保持关闭，理由只有一个——`autoPatchelfHook` 在
  # `__structuredAttrs` 下的 `buildInputs` 传参路径与普通方式不同，而本包
  # 只有一条动态库依赖（libvulkan），没有值得冒险的收益。
  #
  # 其余本仓约定照旧：`strictDeps` 开。
  strictDeps = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    # `libvulkan.so.1` 的唯一来源。注意它**不是** ICD——
    # loader 找到 .so 之后还要有 ICD 才知道怎么跟驱动说话。
    # 本机 `/run/opengl-driver` 不存在（没启用硬件图形栈），所以 ICD 必须由
    # 服务侧显式给（`VK_ICD_FILENAMES`，见 modules/breeze-tts.nix）。
    # **这两件事是分开的，2026-11-23 栽过一次**：以为装了 loader 就能用 GPU，
    # 结果 Breeze 静默回落到 CPU，首块 2500ms。
    vulkan-loader
  ];

  # 上游 tarball 把可执行文件放在根目录，include/ 与 docs/ 也在根。
  # 不打补丁、不跑配置——就是解包摆放。
  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/lib $out/include $out/share/breeze-tts

    # 四个可执行文件：server / cli / convert / quantize。
    # 用 `install -m755` 而不是 `cp -a`——保留执行位，且不让上游的
    # 奇怪权限（比如组可写）传进 store。
    for bin in breeze-server breeze-cli breeze-convert breeze-quantize; do
      install -m755 "$bin" "$out/bin/$bin"
    done

    # 共享库：`autoPatchelfHook` 会在 fixup 阶段补 RUNPATH，
    # 但**不会**自动把 .so 的目录加进自己的搜索路径，所以四个可执行文件
    # 一律用 wrapper 补 `LD_LIBRARY_PATH`——否则运行时找不到 libbreeze.so。
    install -m755 libbreeze.so "$out/lib/libbreeze.so"

    cp -a include/. "$out/include/"
    install -m644 LICENSE THIRD_PARTY_NOTICES.txt README.md "$out/share/breeze-tts/"
    if [ -d docs ]; then cp -a docs "$out/share/breeze-tts/docs"; fi

    for bin in breeze-server breeze-cli breeze-convert breeze-quantize; do
      wrapProgram "$out/bin/$bin" \
        --prefix LD_LIBRARY_PATH : "$out/lib"
    done

    runHook postInstall
  '';

  # 上游 release 只出 x86_64-linux 与 x86_64-windows 两种产物。
  # **不声明 aarch64**：那是"看起来支持"，实际要在 ARM 上从源码重编才行。
  meta = {
    description = "Bilingual English/Mandarin text-to-speech runtime in C++ and GGUF (Vulkan backend, voice cloning)";
    homepage = "https://github.com/HoppouAI/Breeze-TTS-2.cpp";
    changelog = "https://github.com/HoppouAI/Breeze-TTS-2.cpp/releases";
    # 源码 Apache 2.0；**模型权重是另一套许可**，所以模型包单独声明，
    # 不在这里替它背书。
    license = lib.licenses.asl20;
    mainProgram = "breeze-server";
    platforms = [ "x86_64-linux" ];
    maintainers = [ ];
  };
})
