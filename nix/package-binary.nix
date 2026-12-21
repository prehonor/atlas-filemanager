{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  wayland,
  libGL,
  vulkan-loader,
  libxkbcommon,
  libx11,
  libxcb,
  xkeyboard-config,
  fontconfig,
  freetype,
  openssl,
  sqlite,
  zstd,
}:

let
  version = "0.3.1";

  dlopenLibs = [
    libGL
    vulkan-loader
    wayland
  ];
in
stdenv.mkDerivation rec {
  inherit version;
  pname = "atlas";

  src = fetchurl {
    url = "http://127.0.0.1:8889/atlas-${version}-linux-x86_64.tar.gz";
    sha256 = "sha256-Mz5MtRBTif32AJx+3QsK6jEBjdreyR5lRQUQF3L8uj4=";
  };

  nativeBuildInputs = [ autoPatchelfHook makeWrapper ];

  buildInputs = [
    stdenv.cc.cc.lib
    libxkbcommon
    libx11
    libxcb
    fontconfig
    freetype
    openssl
    sqlite
    zstd
    wayland
    libGL
    vulkan-loader
  ];

  # autoPatchelfHook 自动扫描所有 ELF 的 NEEDED 并注入 RPATH；
  # 这里补 dlopen 的库（wayland/libGL/vulkan），它们不出现在 NEEDED 里
  autoPatchelfLibs = dlopenLibs;

  sourceRoot = ".";

  buildPhase = "true";

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a atlas-*-linux-x86_64/bin $out/
    cp -a atlas-*-linux-x86_64/share $out/

    # NixOS 上 XKB 键盘配置路径不在标准位置，GPUI 平台层需要它
    wrapProgram $out/bin/atlas \
      --set XKB_CONFIG_ROOT "${xkeyboard-config}/share/X11/xkb" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath buildInputs}"

    # Companion 二进制同样需要（它们也依赖 GPUI 或 openssl）
    for companion in $out/bin/atlas-search-service $out/bin/atlas-cloud-extension $out/bin/atlas-icon-extension; do
      wrapProgram $companion \
        --set XKB_CONFIG_ROOT "${xkeyboard-config}/share/X11/xkb" \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath buildInputs}"
    done

    runHook postInstall
  '';

  passthru.runtimeLibs = buildInputs;

  meta = with lib; {
    description = "Modern file manager built with Rust and GPUI (binary-only)";
    homepage = "https://atlasnative.com";
    license = licenses.agpl3Plus;
    mainProgram = "atlas";
    platforms = platforms.linux;
  };
}
