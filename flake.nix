{
  description = "Porthole - play multiplayer games without port forwarding";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        lib = pkgs.lib;

        version = "4.0.0";

        sources = {
          x86_64-linux = {
            url = "https://github.com/SeStudio/porthole/releases/download/v${version}/porthole-${version}-linux-x86_64.zip";
            hash = "sha256-xhqa6aZvGkS6NuzjyYXJYyI85keD5dGvs/FT7QmUyA4=";
          };
          aarch64-linux = {
            url = "https://github.com/SeStudio/porthole/releases/download/v${version}/porthole-${version}-linux-aarch64.zip";
            hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="; # update when building on aarch64
          };
        };

        source = sources.${system} or (throw "porthole: unsupported system ${system}");

        src = pkgs.fetchzip {
          inherit (source) url hash;
          stripRoot = false;
        };

        runtimeLibs = with pkgs; [
          # Graphics/windowing libs that may be dlopen'd by wgpu/iced-winit.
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
      {
        packages.default = pkgs.stdenv.mkDerivation {
          pname = "porthole";
          inherit version src;

          nativeBuildInputs = [
            pkgs.autoPatchelfHook
            pkgs.makeWrapper
          ];

          buildInputs = runtimeLibs ++ [
            # for autoPatchelf to satisfy DT_NEEDED
            pkgs.stdenv.cc.cc.lib
          ];

          # Nothing to build; this is a prebuilt release bundle.
          dontConfigure = true;
          dontBuild = true;
          # autoPatchelf will patch ELFs in the fixup phase
          dontStrip = true;

          installPhase = ''
            runHook preInstall

            mkdir -p $out/share/porthole $out/bin
            cp -r . $out/share/porthole/

            # Nix store is read-only; remove portable markers so the app doesn't
            # treat it as a self-updatable portable install.
            rm -f $out/share/porthole/.porthole-portable
            rm -f $out/share/porthole/.porthole-files.json

            chmod +x $out/share/porthole/linux-x86_64/porthole
            chmod +x $out/share/porthole/porthole
            chmod +x $out/share/porthole/porthole-firewall.sh
            chmod +x $out/share/porthole/install-steam-runtime.sh || true

            # Convenience wrapper so `nix run` / profile install works.
            # Use the upstream launcher so it preserves the bundle layout (addons,
            # libsteam_api.so next to the binary, etc.).
            makeWrapper $out/share/porthole/porthole $out/bin/porthole \
              --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}:$out/share/porthole/linux-x86_64"

            runHook postInstall
          '';

          # The launcher resolves itself via readlink -f and looks for binaries relative
          # to its directory, so wrapping the launcher in-place is fine (makeWrapper
          # moves the original aside and creates a shell wrapper).

          meta = with lib; {
            description = "Play multiplayer games together without port forwarding";
            homepage = "https://github.com/SeStudio/porthole";
            license = with licenses; [ gpl3Plus ];
            platforms = [ "x86_64-linux" ];
            mainProgram = "porthole";
            sourceProvenance = with sourceTypes; [ binaryNativeCode ];
          };
        };

        apps.default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/porthole";
        };

        devShells.default = pkgs.mkShell {
          packages = [ self.packages.${system}.default ];
        };
      });
}
