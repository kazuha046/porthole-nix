# porthole-nix

Nix flake for [Porthole](https://github.com/SeStudio/porthole) (v4.0.0) — a tool for playing multiplayer games over Steam networking without port forwarding.

This packages the official Linux release binary with NixOS-compatible library paths (patched ELF + runtime libraries), so it runs on NixOS.

## Run

```sh
nix run .#
```

Or from GitHub (after pushing this repo):

```sh
nix run github:<owner>/porthole-nix
```

## Build

```sh
nix build .#
./result/bin/porthole --help
```

## Minecraft (example)

1. Start Minecraft and open your world to LAN / start a dedicated server (note the port, e.g. `25565`).
2. Launch Porthole (`nix run .#`).
3. In the GUI: create a lobby, add the game's port (TCP `25565` for a typical Java server; add UDP too if the game needs it), then share the code with your friend.
4. Your friend opens Porthole, enters the code/connects, then connects in Minecraft to the address Porthole shows (usually `127.0.0.1:<port>`).

CLI equivalent (host):

```sh
nix run .# -- expose tcp/127.0.0.1:25565
```

CLI equivalent (client, replace `CODE`):

```sh
nix run .# -- connect CODE
```

## Notes

- Packaged from the official `porthole-4.0.0-linux-x86_64.zip` release (binary provenance). Source/build-from-source packaging is possible but heavier due to vendored submodules and a Rust nightly toolchain.
- The portable self-update marker is removed in the Nix store install (the store is read-only). Update by bumping `version`/hash in `flake.nix`.
- Porthole may ask for elevated permissions for its firewall helper when opening ports; this is upstream behavior.
- GUI uses wgpu/iced; the wrapper provides Vulkan/GL/Wayland/X11 libraries. If rendering fails, try `--render-backend gl` or `--render-backend software`.
