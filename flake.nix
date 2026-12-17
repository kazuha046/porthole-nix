{
  description = "Porthole - play multiplayer games without port forwarding";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forEachSystem = lib.genAttrs systems;

      mkPorthole = pkgs:
        let
          version = "4.0.0";

          sources = {
            x86_64-linux = {
              url = "https://github.com/SeStudio/porthole/releases/download/v${version}/porthole-${version}-linux-x86_64.zip";
              hash = "sha256-xhqa6aZvGkS6NuzjyYXJYyI85keD5dGvs/FT7QmUyA4=";
            };
            aarch64-linux = {
              url = "https://github.com/SeStudio/porthole/releases/download/v${version}/porthole-${version}-linux-aarch64.zip";
              hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="; # TODO: update hash for aarch64
            };
          };

          source =
            sources.${pkgs.stdenv.hostPlatform.system}
              or (throw "porthole: unsupported platform ${pkgs.stdenv.hostPlatform.system}");

          src = pkgs.fetchzip {
            inherit (source) url hash;
            stripRoot = false;
          };

          runtimeLibs = with pkgs; [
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
        pkgs.stdenv.mkDerivation {
          pname = "porthole";
          inherit version src;

          nativeBuildInputs = [
            pkgs.autoPatchelfHook
            pkgs.makeWrapper
          ];

          buildInputs = runtimeLibs ++ [
            pkgs.stdenv.cc.cc.lib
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

            chmod +x $out/share/porthole/linux-x86_64/porthole
            chmod +x $out/share/porthole/porthole
            chmod +x $out/share/porthole/porthole-firewall.sh
            chmod +x $out/share/porthole/install-steam-runtime.sh || true

            # Use the upstream launcher so the bundle layout is preserved
            # (addons, libsteam_api.so next to the binary, etc.).
            makeWrapper $out/share/porthole/porthole $out/bin/porthole \
              --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}:$out/share/porthole/linux-x86_64"

            runHook postInstall
          '';

          meta = {
            description = "Play multiplayer games together without port forwarding";
            homepage = "https://github.com/SeStudio/porthole";
            license = with lib.licenses; [ gpl3Plus ];
            # aarch64-linux release exists upstream, but the hash is not pinned yet.
            platforms = [ "x86_64-linux" ];
            mainProgram = "porthole";
            sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
          };
        };
    in
    {
      packages = forEachSystem (platform:
        let
          pkgs = nixpkgs.legacyPackages.${platform};
        in
        {
          porthole = mkPorthole pkgs;
          default = self.packages.${platform}.porthole;
        });

      apps = forEachSystem (platform: {
        default = {
          type = "app";
          program = "${self.packages.${platform}.default}/bin/porthole";
        };
      });

      overlays.default = final: _prev: {
        porthole = mkPorthole final;
      };

      nixosModules.default = { config, lib, pkgs, ... }:
        let
          cfg = config.programs.porthole;
        in
        {
          options.programs.porthole = {
            enable = lib.mkEnableOption "Porthole";

            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
              defaultText = lib.literalExpression "inputs.porthole.packages.${pkgs.stdenv.hostPlatform.system}.default";
              description = "The Porthole package to install.";
            };
          };

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ cfg.package ];
          };
        };

      homeManagerModules.default = { config, lib, pkgs, ... }:
        let
          cfg = config.programs.porthole;
        in
        {
          options.programs.porthole = {
            enable = lib.mkEnableOption "Porthole";

            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
              defaultText = lib.literalExpression "inputs.porthole.packages.${pkgs.stdenv.hostPlatform.system}.default";
              description = "The Porthole package to install.";
            };
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ cfg.package ];
          };
        };

      # Alias for consumers that use homeModules.
      homeModules.default = self.homeManagerModules.default;
    };
}
