{ lib
, stdenv
, fetchzip
, autoPatchelfHook
, makeWrapper
, vulkan-loader
, libGL
, libxkbcommon
, wayland
, libx11
, libxcursor
, libxrandr
, libxi
, libxext
, libxfixes
, libxcb
, libxrender
, dbus
}:
let
  version = "4.0.0";

  sources = {
    x86_64-linux = {
      url = "https://github.com/SeStudio/porthole/releases/download/v${version}/porthole-${version}-linux-x86_64.zip";
      hash = "sha256-xhqa6aZvGkS6NuzjyYXJYyI85keD5dGvs/FT7QmUyA4=";
    };
    aarch64-linux = {
      url = "https://github.com/SeStudio/porthole/releases/download/v${version}/porthole-${version}-linux-aarch64.zip";
      hash = "sha256-wfilTak6QWDv7MrDtiWFgtHLtuZSHBioDEZshJHNmJI=";
    };
  };

  source =
    sources.${stdenv.hostPlatform.system}
      or (throw "porthole: unsupported platform ${stdenv.hostPlatform.system}");

  src = fetchzip {
    inherit (source) url hash;
    stripRoot = false;
  };

  runtimeLibs = [
    # Graphics/windowing libraries that may be dlopen'd by wgpu/iced.
    vulkan-loader
    libGL
    libxkbcommon
    wayland
    libx11
    libxcursor
    libxrandr
    libxi
    libxext
    libxfixes
    libxcb
    libxrender
    dbus
    stdenv.cc.cc.lib
  ];
in
stdenv.mkDerivation {
  pname = "porthole";
  inherit version src;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = runtimeLibs ++ [
    stdenv.cc.cc.lib
  ];

  # Prebuilt release bundle; nothing to compile.
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/porthole $out/bin
    cp -r . $out/share/porthole/

    # Nix store is read-only; remove portable markers so the app does not
    # treat it as a self-updatable portable install.
    rm -f $out/share/porthole/.porthole-portable
    rm -f $out/share/porthole/.porthole-files.json

    archDir="linux-${stdenv.hostPlatform.parsed.cpu.name}"
    if [ ! -d "$out/share/porthole/$archDir" ]; then
      # Fallback for naming differences (e.g. x86_64/amd64, aarch64/arm64).
      archDir="$(find "$out/share/porthole" -maxdepth 1 -type d -name 'linux-*' -printf '%f\n' | head -n1)"
    fi
    if [ -z "$archDir" ] || [ ! -d "$out/share/porthole/$archDir" ]; then
      echo "Could not find linux-* payload directory in release archive" >&2
      exit 1
    fi

    chmod +x "$out/share/porthole/$archDir/porthole"
    chmod +x $out/share/porthole/porthole
    chmod +x $out/share/porthole/porthole-firewall.sh
    chmod +x $out/share/porthole/install-steam-runtime.sh || true

    # Use the upstream launcher so the bundle layout is preserved
    # (addons, libsteam_api.so next to the binary, etc.).
    makeWrapper $out/share/porthole/porthole $out/bin/porthole \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}:$out/share/porthole/$archDir"

    # Install desktop entry and icon for application launchers.
    install -Dm644 $out/share/porthole/org.sestudio.porthole.desktop $out/share/applications/org.sestudio.porthole.desktop
    install -Dm644 $out/share/porthole/porthole.png $out/share/icons/hicolor/256x256/apps/org.sestudio.porthole.png

    runHook postInstall
  '';

  meta = {
    description = "Play multiplayer games together without port forwarding";
    homepage = "https://github.com/SeStudio/porthole";
    license = with lib.licenses; [ gpl3Plus ];
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "porthole";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
