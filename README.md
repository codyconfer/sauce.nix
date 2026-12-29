[![ci](https://github.com/codyconfer/sauce.nix/actions/workflows/ci.yml/badge.svg)](https://github.com/codyconfer/sauce.nix/actions/workflows/ci.yml)
[![cd](https://github.com/codyconfer/sauce.nix/actions/workflows/cd.yml/badge.svg)](https://github.com/codyconfer/sauce.nix/actions/workflows/cd.yml)

# .sauce Nix configuration

A modular NixOS and Home Manager configuration for Linux machines. It provides reusable machine, desktop, and capability profiles; it does **not** install Nix, partition disks, or switch a running system automatically. Use Nix 2.26 or newer for the root flake's relative inputs.

## Start here

1. Install NixOS and keep the generated `configuration.nix` and `hardware-configuration.nix` on the machine. Hardware, disks, bootloader, accounts, and `system.stateVersion` remain machine-local.
2. Enable `nix-command` and `flakes`, then create a machine-local `/etc/nixos/flake.nix` that imports this repository's `sauce.nixosModules.default` and the profiles you want.
3. Set `sauce.system.user` and `sauce.system.homeStateVersion` locally. Build and review before switching:

   ```sh
   sudo nixos-rebuild build --flake .#local
   sudo nixos-rebuild switch --flake .#local
   ```

See [the setup and operations guide](docs/guide.md) for a complete flake example, machine selections, required credentials, and recovery instructions.

## Profiles and modules

- `sauce.nixosModules.default` composes the base system; add profiles under `sauce.nixosModules.profiles.*` as needed.
- `sauce.nixosModules.vanir`, `.odin`, and `.tyr` provide committed machine selections. Keep each host's hardware and installation-specific settings local.
- Guest profiles (`bifrost`, `helheim`, `ratatoskr-1`, `ratatoskr-2`, `thor`, and `heimdall`) are documented in the [guest profile guide](docs/guide.md#yggdrasil-guest-profiles).
- Standalone Home Manager and leaf flakes are supported; see [Home Manager and selections](docs/guide.md#home-manager).

## Repository layout

- `machines/` — committed machine profile selections
- `modules/`, `lib/` — system integration and shared definitions
- `flakes/` — independently usable flakes and packages
- `dotfiles/` — maintained user configuration
- `docs/guide.md` — detailed setup, profile, service, security, and recovery guidance

## Validate

```sh
nix fmt --max-jobs 0 --no-update-lock-file -- --check $(git ls-files '*.nix')
nix flake check --no-build --all-systems --no-update-lock-file
```

For local regression and VM checks, see [validation and CI](docs/guide.md#validation-and-ci). CI evaluates and formats; it does not build or run the VM checks.
