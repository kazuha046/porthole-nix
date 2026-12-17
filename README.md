# porthole-nix

> **AI-generated:** This repository (flake, packaging, modules, CI, and documentation) was generated with AI assistance. Review before using in production.

Nix flake for [Porthole](https://github.com/SeStudio/porthole) — a desktop/CLI tool that lets friends play multiplayer games together without port forwarding (Steam networking / relay based).

This flake packages the official Porthole Linux release binary for NixOS (ELF patching + runtime libraries), so it runs on NixOS without `steam-run`.

- Repository: https://github.com/kazuha046/porthole-nix
- Upstream project: https://github.com/SeStudio/porthole

## Requirements

- NixOS (or Nix) with flakes enabled
- `x86_64-linux` or `aarch64-linux` (official upstream release assets)

## What you need to do on NixOS

1. Enable flakes (if you have not already) in your NixOS configuration:
   ```nix
   nix.settings.experimental-features = [ "nix-command" "flakes" ];
   ```
2. Add this flake input and enable `programs.porthole.enable = true` (see NixOS/Home Manager examples below), then rebuild.
3. Run `porthole` (GUI) or use the CLI.
4. When Porthole asks for administrator permissions to add firewall rules for a session, approve it. This is how it opens the needed local firewall access for the selected game ports.
5. No router port forwarding is required. Both host and friend must be connected through Porthole (host shares a code, friend connects with that code).

## Quick run (no install)

From a local checkout:

```sh
nix run .#
```

From GitHub:

```sh
nix run github:kazuha046/porthole-nix
```

## Binary cache (Cachix)

This flake includes Cachix configuration for `kazuha046.cachix.org`.

- Public key: `kazuha046.cachix.org-1:3SMPktyoEKDsELSFbxZEi7zgWUP8LFKhCYQBIZJsJ1k=`
- Substituter: `https://kazuha046.cachix.org`

When you use this flake, Nix may prompt to trust/use the flake's configured substituter (because `nixConfig` is set in `flake.nix`). If you want to configure it manually on NixOS:

```nix
{
  nix.settings = {
    substituters = [ "https://kazuha046.cachix.org" ];
    trusted-public-keys = [
      "kazuha046.cachix.org-1:3SMPktyoEKDsELSFbxZEi7zgWUP8LFKhCYQBIZJsJ1k="
    ];
  };
}
```

> Note: The GitHub Actions workflow in this repo can push builds to Cachix. It requires a repository secret named `CACHIX_AUTH_TOKEN` (write/read token). It does **not** use GitHub Pages for the binary cache.

## Install / enable on NixOS (system module)

Add this flake as an input and enable the module:

```nix
# flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    porthole.url = "github:kazuha046/porthole-nix";
    # Optional: keep porthole's nixpkgs in sync with yours
    # porthole.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, porthole, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        porthole.nixosModules.default
        ({ ... }: {
          programs.porthole.enable = true;
        })
      ];
    };
  };
}
```

Then rebuild:

```sh
sudo nixos-rebuild switch --flake .#my-host
```

After rebuild, `porthole` is available in `PATH`.

## Install / enable with Home Manager (module)

```nix
# flake.nix (example)
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    porthole.url = "github:kazuha046/porthole-nix";
  };

  outputs = { nixpkgs, home-manager, porthole, ... }: {
    homeConfigurations."user@host" = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [
        porthole.homeManagerModules.default
        ({ ... }: {
          programs.porthole.enable = true;
        })
      ];
    };
  };
}
```

Then apply your Home Manager configuration as usual. You can also use `porthole.homeModules.default` (alias).

## Module options

Both modules provide:

- `programs.porthole.enable` — install Porthole.
- `programs.porthole.package` — package to use (defaults to this flake's package for the current platform).

Example override:

```nix
programs.porthole = {
  enable = true;
  # package = inputs.porthole.packages.${pkgs.stdenv.hostPlatform.system}.default;
};
```

## How to use (Minecraft example)

Porthole tunnels game traffic, so players do not need router port forwarding.

### Host

1. Start Minecraft and open your world to LAN (or start a dedicated server).
2. Note the port (Minecraft LAN shows it in chat; dedicated Java server is usually `25565`).
3. Start Porthole:

   ```sh
   porthole
   ```

4. In the Porthole GUI, create a lobby/session, add the game port (for Java Minecraft, usually `TCP 25565`; add UDP too only if needed by your setup/modpack), then share the generated code with your friend.
5. For games that need LAN discovery, enable **Virtual LAN** in the lobby.

CLI (host):

```sh
porthole expose tcp/127.0.0.1:25565
```

### Friend (client)

1. Start Porthole.
2. Enter the host's share code and connect.
3. In Minecraft, connect to the local address shown by Porthole (commonly `127.0.0.1:<port>`).

CLI (client):

```sh
porthole connect <CODE>
```

## NixOS notes / troubleshooting

- **No port forwarding needed:** Porthole is designed to work without router port forwarding.
- **Firewall:** Porthole includes a firewall helper (`porthole-firewall.sh`) and may ask for elevation when it needs to open local firewall rules. This is normal upstream behavior. If a connection does not work, make sure your local firewall allows the traffic Porthole is trying to expose (or approve the helper prompt).
- **Steam:** A Steam client is not required for code-based hosting/joining (`--anonymous` mode is supported by Porthole). If you use Steam features, install Steam normally on NixOS.
- **GUI rendering issues:** the wrapper provides Vulkan/GL/Wayland/X11 libraries. If the window does not render correctly, try:

  ```sh
  porthole --render-backend gl
  # or
  porthole --render-backend software
  ```

- **Self-updates:** the upstream portable self-update marker is removed in the Nix store package (Nix store is read-only). Update by updating this flake/package.

## Project layout

- `flake.nix` — flake outputs (packages/apps/modules/overlay + Cachix nixConfig)
- `nix/package.nix` — Porthole package definition
- `nix/modules/nixos.nix` — NixOS module (`programs.porthole`)
- `nix/modules/home-manager.nix` — Home Manager module (`programs.porthole`)
- `.github/workflows/ci.yml` — CI build/check and Cachix push
- `devenv.nix` / `devenv.yaml` — local devenv config (optional)

## Development

```sh
nix flake check --all-systems
nix build .#
./result/bin/porthole --help
nix run .# -- --version
```

## Packaging details

- Source: official GitHub release assets (`porthole-<version>-linux-x86_64.zip`, `porthole-<version>-linux-aarch64.zip`)
- Packaging method: prebuilt binary + `autoPatchelfHook` + runtime `LD_LIBRARY_PATH` wrapper
- License: Porthole is GPL-3.0-or-later (see upstream). Branding/assets have separate upstream terms.

## Disclaimer

This is an unofficial Nix packaging. Porthole is developed by SeStudio.
