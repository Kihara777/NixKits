{
  lib,
  stdenv,
  fetchurl,
  # **她 2026-11-27 定的词**：这个选项切的是**量化档**，不是「官方/非官方」。
  # 官方只有一个来源（`HoppouAI/Breeze-TTS-2.cpp`）；「切来源」是伪需求，
  # 那是我早期把第三方的 `cstr` 转换误当官方之后编出来的。
  #
  # 参数名不叫 `version`：Nix 里那是**包版本**（本包是 2026-11-27），
  # 两者同名会让 `breeze-tts-model.override { version = "q6_k"; }` 与
  # 「把包版本改成 q6_k」长得一模一样。所以这里叫 `modelVersion`，
  # 而它的取值就是量化档名。
  modelVersion ? "q8_0",
}:

# Breeze-TTS-2 的 GGUF 模型权重。
#
# ## 来源（2026-11-27 查实，不是猜的）
#
# 官方仓库是 `HoppouAI/Breeze-TTS-2.cpp`（112 万下载）。**不是** `cstr/breeze-tts-2-GGUF`
# ——那是第三方用自己的参数转的，tensor 清单与官方不同（本机 3,568,844,480 字节
# 对 cstr 的 3,426,639,936，差 135 MB）。
#
# 这条我自己栽过：一开始拿 cstr 那份去比本机的文件，比出「不一致」，
# 差点把「另一个人的转换」当成官方版本，进而怀疑本机那份是来源不明的。
# 真正钉住来源的是 sha256：
#
#     本机  a02bcc4b69b0601032727f8040c4942149b1b73aa0f69022fe5aaa6a8f0ef879
#     官方  HoppouAI/Breeze-TTS-2.cpp → breeze-tts-2-q8_0.gguf（同一串）
#
# ## 为什么模型单独成包
#
# 3.4 GB。塞进 `breeze-tts` 那个包会让每次 `nixos-rebuild` 的闭包多背一份、
# `nix store gc` 之后重下 3.4 GB；而模型**不随二进制版本走**——0.1.7 换 0.1.8
# 的时候模型往往还是同一个。所以它是独立的派生，由 NixOS 模块按需引用。
#
# 「构建时自动下载」仍然成立：下载发生在**这个** derivation 上。
#
# ## 每档是什么
#
# | `modelVersion` | 大小 | 说明 |
# |---|---|---|
# | `f16` | 6.28 GB | 无损参考档 |
# | `q8_0` | **3.57 GB** | **默认。她的「中文大肥鱼优化版」就是这一档** |
# | `q8_0-dd4` | 3.40 GB | codebook 另一套处理（dd2/dd4 是实验分支） |
# | `q6_k` | 3.07 GB | 省显存一档，质量略降 |
# | `q4_k` | 2.54 GB | 最省，质量明显下降 |
#
# 各档 sha256 于 2026-12-22 从官方仓库的 tree API（lfs.oid）取得；其中 q8_0
# 与早先本机文件实测值一致。这样每个量化档都能独立构建，不再停在 fakeHash。
let
  files = {
    f16      = { file = "breeze-tts-2-f16.gguf";      sha256 = "sha256-23QM1GTXXyY1qJFYbwg8W0Zv1jVCvr2Vf+eJAySwTDU="; };
    q8_0     = { file = "breeze-tts-2-q8_0.gguf";     sha256 = "sha256-oCvMS2mwYBAycn+AQMSUIUmxtzqg9pAi/lqqao8O+Hk="; };
    q8_0-dd2 = { file = "breeze-tts-2-q8_0-dd2.gguf"; sha256 = "sha256-xDFV/deD5Fn4THi4j2zZHoM8+LVGSfKJ3nglE57i0ck="; };
    q8_0-dd4 = { file = "breeze-tts-2-q8_0-dd4.gguf"; sha256 = "sha256-UkjzSDiMt/2QSovePmU4Og+8Vi0v5I18N1zxc3LTdRs="; };
    q6_k     = { file = "breeze-tts-2-q6_k.gguf";     sha256 = "sha256-DrUd5svM1UscQIGYeXJUrEazy9VcoRdMYw6qxtAQZNM="; };
    q4_k     = { file = "breeze-tts-2-q4_k.gguf";     sha256 = "sha256-SDQY+7tDj18cCNvisBfkLbDx0SZ2XNP3cthiKjCkkVw="; };
    q4_k-dd2 = { file = "breeze-tts-2-q4_k-dd2.gguf"; sha256 = "sha256-bWdfjBzkO902hInpyfUqcl6e3iPju/M47FycMdgWnPA="; };
  };
  chosen =
    files.${modelVersion}
      or (throw "breeze-tts-model: 未知的 modelVersion `${modelVersion}`。可选：${lib.concatStringsSep ", " (builtins.attrNames files)}");
in
stdenv.mkDerivation {
  pname = "breeze-tts-model-${modelVersion}";
  version = "2026-11-27";

  # 没钉 hash 的档位用 `lib.fakeHash`：构建会停在 mismatch 并打印真值，
  # 回填一次即可。**这比写一个抄来的 hash 好**——抄来的错了也能构建成功，
  # 而错的内容运行起来只会表现为「音色有点怪」。
  src = fetchurl {
    url = "https://huggingface.co/HoppouAI/Breeze-TTS-2.cpp/resolve/main/${chosen.file}";
    hash = if chosen.sha256 == null then lib.fakeHash else chosen.sha256;
  };

  # **只给文件名，不给完整路径。**
  #
  # 原来这里还有一个 `modelPath = "${placeholder "out"}/share/…"`，那是个陷阱：
  # `placeholder` 只在**本 derivation 的 builder 上下文**里被替换成 `$out`。
  # 被 NixOS 模块取出来、插进另一个 derivation（systemd unit 的文本）时，
  # 它会被替换成**那个** derivation 的 out —— 实测结果是
  #   ExecStart = …/bin/breeze-server /nix/store/xxx-unit-breeze-tts.service/share/breeze-tts/…
  # 而那个路径根本不存在。服务启动时会报「模型文件不存在」，
  # 看不出是路径拼错还是模型没构建。
  #
  # 所以：文件名由包报（它知道自己在哪个档），**拼路径由调用方做**，
  # 用 `${最终 derivation 的 outPath}` —— 那是真字符串，不随上下文变。
  passthru = {
    modelFile = chosen.file;
  };

  dontUnpack = true;
  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/breeze-tts
    # 只改名不改内容：目标名固定为 `breeze-tts-2-q8_0.gguf` 之类，
    # 让服务配置不必知道 variant 拼写。
    install -m644 "$src" "$out/share/breeze-tts/${chosen.file}"
    runHook postInstall
  '';

  meta = {
    description = "GGUF weights for Breeze-TTS-2 (${modelVersion}), bilingual English/Mandarin TTS with voice cloning";
    homepage = "https://huggingface.co/HoppouAI/Breeze-TTS-2.cpp";
    # **不许在这里写 asl20**：源码是 Apache 2.0，但**模型权重是另一套许可**
    # （上游 README 明写「源码 Apache 2.0；权重另行授权」）。
    # 用 `unfree` 如实标注，让下游自己判断——替它背书是最不该犯的那类错。
    license = lib.licenses.unfree;
    platforms = lib.platforms.all;
    maintainers = [ ];
  };
}
