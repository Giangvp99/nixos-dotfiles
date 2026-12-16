# Repository Guidelines

## Project Structure

`flake.nix` defines the buildable NixOS hosts, currently `j4n9-proxmox` and
`j4n9-boxes`. The laptop is reference-only. Register each host directory once in `hosts` or `referenceHosts`.
Keep machine-specific settings in `hosts/` and personal settings in `users/`.

- Place reusable system services and hardware configuration in `modules/nixos/`.
- Place Home Manager applications, shells, and user services in `modules/home/`.
- Compose modules in `profiles/`. See `docs/adding-module.md` for examples.
- Read `dots/AGENTS.md` before editing desktop files. Hyprland Lua lives in
  `dots/hypr/`, Quickshell QML in `dots/quickshell/`, and shell assets in
  `dots/quickshell/assets/`.

## Build and Validation

Run these commands from the repository root. Stage new source files before
building so the Git-backed flake includes them.

- `nix fmt` runs the treefmt configuration in `treefmt.nix`, which enables
  nixpkgs-fmt, deadnix, and statix. Review the resulting diff.
- `nix flake check` evaluates flake outputs and runs the formatting check.
- `nixos-rebuild build --flake .#j4n9-proxmox` builds the system without
  activating it. Substitute the affected host name.
- `sudo nixos-rebuild test --flake .#j4n9-proxmox` activates the configuration
  temporarily. Run it only on the matching machine.

## Coding Style and Naming

Use two-space indentation in Nix and lowercase, hyphenated module filenames.
Give each module one responsibility. Declare an option under `my.*` with
`lib.mkEnableOption` and guard its configuration with `lib.mkIf`. Install
packages in the owning module. Import and enable it explicitly in a profile.

## Testing Guidelines

For Hyprland mode changes, run `lua dots/hypr/tests/modes.lua` with Lua 5.4+
and add regression cases alongside the existing scenarios. The suite mocks
Hyprland. Consult `dots/hypr/tests/README.md` before running live integration
tests, which change focus and create temporary outputs.

Run individual checks with `nix build --no-link -L .#checks.x86_64-linux.lua-syntax`.
See `docs/testing.md` for the full list and desktop test requirements.

## Commits and Pull Requests

Recent commits mix plain summaries and scoped subjects. Prefer a concise
subject such as `feat(proxmox): enable desktop notifications`. In pull
requests, describe the behavior change, list affected hosts and validation
results, link related issues, and include screenshots for visible UI changes.

Use the injected `pkgsUnstable` for unstable packages. Set checkout paths via
`my.paths.repository`. Home Manager receives `repoPaths`. Override Hyprland
commands under `my.desktop.hyprland` and log in again after activation.
Live Lua edits only require a reload. See `docs/architecture.md`.
