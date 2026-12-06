# Multi-DE & Hybrid Theming Architecture

This configuration supports cleanly isolated **KDE Plasma 6** and **GNOME** desktop environments with declarative, cross-DE theming powered by **Stylix**, **plasma-manager**, and custom theme packages.

## Architecture

- **System DE isolation** ([hosts/nixos/system/desktop/](../hosts/nixos/system/desktop/)): `kde.nix` and `gnome.nix` are never imported together. Each target in [flake.nix](../flake.nix) selects exactly one system desktop module (display manager, XDG portals, PAM rules, and DE packages).
- **Home Manager DE isolation** ([modules/home-manager/desktop/](../modules/home-manager/desktop/)): `kde.nix` (using `plasma-manager` + Kvantum) and `gnome.nix` (using Stylix + `dconf` extension settings) are loaded exclusively for their matching target.
- **Theme registry** ([modules/theme/](../modules/theme/)):
  - [modules/theme/default.nix](../modules/theme/default.nix) declares `my.desktop`, `my.theme`, and `my.themeConfig`, and configures Stylix's shared Base16 palette, wallpaper, cursor, icon theme, and fonts.
  - [modules/theme/themes/layan.nix](../modules/theme/themes/layan.nix) and [modules/theme/themes/catppuccin-mocha.nix](../modules/theme/themes/catppuccin-mocha.nix) define per-theme palettes and KDE-native theme packages.
- **Custom `layan-kde` package** ([modules/home-manager/programs/pkgs/layan-kde/default.nix](../modules/home-manager/programs/pkgs/layan-kde/default.nix)): Packages `vinceliuice/Layan-kde` for Plasma 6.

## Switching Desktop Environments

Because switching between SDDM (KDE) and GDM (GNOME) replaces the active display manager, prefer `boot` + reboot for a clean handoff:

```sh
# Switch to GNOME
sudo nixos-rebuild boot --flake .#nixos-gnome && sudo reboot

# Switch back to KDE Plasma 6
sudo nixos-rebuild boot --flake .#nixos-kde && sudo reboot
```

`.#nixos` remains an alias to `.#nixos-kde`, so `sudo nixos-rebuild switch --flake .#nixos` continues to work as before.

## Switching Themes

Available targets in [flake.nix](../flake.nix):

- `.#nixos-kde-layan` / `.#nixos-kde-catppuccin`
- `.#nixos-gnome-layan` / `.#nixos-gnome-catppuccin`

**One-off / test switch:**

```sh
sudo nixos-rebuild switch --flake .#nixos-kde-catppuccin
```

**Change the default theme permanently:** edit `activeTheme` in [flake.nix](../flake.nix) (`"layan"` or `"catppuccin-mocha"`), then rebuild `.#nixos`, `.#nixos-kde`, or `.#nixos-gnome`.

## Extending

- **Add a new theme**:
  1. Create `modules/theme/themes/<name>.nix` returning the same schema (`polarity`, `base16Scheme`, `wallpaper`, `cursor`, `icons`, `kde`).
  2. Register it in `themes` inside [modules/theme/default.nix](../modules/theme/default.nix).
  3. Optionally expose convenience `nixosConfigurations` entries in [flake.nix](../flake.nix).
- **Add a new DE**:
  1. Create `hosts/nixos/system/desktop/<de>.nix` and `modules/home-manager/desktop/<de>.nix`.
  2. Add `"<de>"` to the `my.desktop` enum in [modules/theme/default.nix](../modules/theme/default.nix).
  3. Add a `mkHost { desktop = "<de>"; }` entry in [flake.nix](../flake.nix).

## Key Pitfalls Solved

- **Avoiding `gnome-shell` source rebuilds**: `stylix.overlays.enable = false;` in [modules/theme/default.nix](../modules/theme/default.nix) prevents Stylix from overriding `gnome-shell` and forcing a local build; GNOME Shell still gets themed via `gnomeExtensions.user-themes`.
- **Avoiding KDE / Stylix conflicts**: On KDE ([modules/home-manager/desktop/kde.nix](../modules/home-manager/desktop/kde.nix)), `stylix.targets.kde.enable = false;` and `stylix.targets.qt.enable = false;` are set so `plasma-manager` and Kvantum own Plasma 6 natively while Stylix handles GTK and CLI apps.
- **`Layan-kde` on NixOS + Plasma 6**: The derivation strips legacy `metadata.desktop` duplicates from `aurorae/`, `plasma/`, and `wallpapers/` (keeping `metadata.json`), retains `sddm/6.0`'s `metadata.desktop` (`QtVersion=6`), and patches hardcoded `/usr/share/sddm/themes` paths in `Main.qml` to `$out/share/sddm/themes`.
- **Fontconfig, GRUB & Stylix-managed apps**: `stylix.targets.fontconfig.enable = false;` keeps [hosts/nixos/system/fonts.nix](../hosts/nixos/system/fonts.nix) as the single source of truth, `stylix.targets.grub.enable = false;` preserves `sleek-grub-theme` in [hosts/nixos/system/boot/efi.nix](../hosts/nixos/system/boot/efi.nix), and Firefox, Zen Browser, VS Code, and Fish are themed by Stylix with existing browser profiles preserved in [browsers.nix](../modules/home-manager/programs/browsers.nix), VS Code settings preserved in [vscode-settings.json](../modules/home-manager/programs/vscode-settings.json), and `backupFileExtension = "hm-backup"` in [flake.nix](../flake.nix).
