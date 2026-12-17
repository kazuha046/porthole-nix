{
  description = "Porthole - play multiplayer games without port forwarding";

  nixConfig = {
    extra-substituters = [ "https://kazuha046.cachix.org" ];
    extra-trusted-public-keys = [
      "kazuha046.cachix.org-1:3SMPktyoEKDsELSFbxZEi7zgWUP8LFKhCYQBIZJsJ1k="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forEachSystem = lib.genAttrs systems;
    in
    {
      packages = forEachSystem (platform:
        let
          pkgs = nixpkgs.legacyPackages.${platform};
        in
        {
          porthole = pkgs.callPackage ./nix/package.nix { };
          default = self.packages.${platform}.porthole;
        });

      apps = forEachSystem (platform: {
        default = {
          type = "app";
          program = "${self.packages.${platform}.default}/bin/porthole";
        };
      });

      overlays.default = final: _prev: {
        porthole = final.callPackage ./nix/package.nix { };
      };

      nixosModules.default = import ./nix/modules/nixos.nix self;
      homeManagerModules.default = import ./nix/modules/home-manager.nix self;

      # Alias for consumers that use homeModules.
      homeModules.default = self.homeManagerModules.default;
    };
}
