# Multi-DE & Hybrid Theming Architecture

This configuration supports cleanly isolated **KDE Plasma 6** and **GNOME** desktop environments with declarative, cross-DE theming powered by **Stylix**, **plasma-manager**, and custom theme packages.

## Architecture

- **System DE isolation** ([hosts/nixos/system/desktop/](../hosts/nixos/system/desktop/)): `kde.nix` and `gnome.nix` are never imported together. Each target in [flake.nix](../flake.nix) selects exactly one system desktop module (display manager, XDG portals, PAM rules, and DE packages).
- **Home Manager DE isolation** ([modules/home-manager/desktop/](../modules/home-manager/desktop/)): `kde.nix` (using `plasma-manager` + Kvantum) and `gnome.nix` (using Stylix + `dconf` extension settings) are loaded exclusively for their matching target.
- **Theme registry** ([modules/theme/](../modules/theme/)):
  - [modules/theme/default.nix](../modules/theme/default.nix) declares `my.desktop`, `my.theme`, and `my.themeConfig`, and configures Stylix's shared Base16 palette, wallpaper, cursor, icon theme, and fonts.
  - [modules/theme/themes/qogir.nix](../modules/theme/themes/qogir.nix), [modules/theme/themes/catppuccin-mocha.nix](../modules/theme/themes/catppuccin-mocha.nix), [modules/theme/themes/dracula.nix](../modules/theme/themes/dracula.nix), and [modules/theme/themes/psion.nix](../modules/theme/themes/psion.nix) define per-theme palettes and KDE-native theme packages.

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

- `.#nixos-kde-qogir` / `.#nixos-kde-catppuccin` / `.#nixos-kde-dracula` / `.#nixos-kde-psion`
- `.#nixos-gnome-qogir` / `.#nixos-gnome-catppuccin` / `.#nixos-gnome-dracula` / `.#nixos-gnome-psion`

**One-off / test switch:**

```sh
sudo nixos-rebuild switch --flake .#nixos-kde-catppuccin
```

**Change the default theme permanently:** edit `activeTheme` in [flake.nix](../flake.nix) (`"qogir"`, `"catppuccin-mocha"`, `"dracula"`, or `"psion"`), then rebuild `.#nixos`, `.#nixos-kde`, or `.#nixos-gnome`.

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
- **`Qogir` on NixOS + Plasma 6**: [qogir.nix](../modules/theme/themes/qogir.nix) overrides `pkgs.qogir-kde` to generate Plasma 6 `metadata.json` for Aurorae (`Qogir-dark`), strip legacy `metadata.desktop` duplicates, remove duplicate non-`current-color-scheme` `<style>` blocks in Plasma desktoptheme SVGs (which otherwise force white popup/tooltip backgrounds in Plasma 6 `KSvg`), derive `widgets/tabbar.svg` from `libplasma`'s `default/widgets/tabbar.svgz` with `south`/`north` and `east`/`west` swapped (clean `#5294e2` accent line on the bottom screen edge with 3px side insets and zero grey bleed), and overrides `pkgs.qogir-icon-theme` to copy/recolor `Qogir-Dark/symbolic` (`#5d656b` → `#d3dae3`) and inherit `breeze-dark`. SDDM uses `SilentSDDM` (`uiriansan/SilentSDDM`, imported only in [hosts/nixos/system/desktop/kde.nix](../hosts/nixos/system/desktop/kde.nix) with per-theme presets: `"default"` + Qogir Dark colors for Qogir, `"catppuccin-mocha"` for Catppuccin Mocha) instead of `sddm-astronaut`, automatically matching the active theme's desktop `wallpaper`, and `plasma-manager` syncs `kscreenlocker.appearance.wallpaper` to match.
- **`Dracula` on NixOS + Plasma 6**: [dracula.nix](../modules/theme/themes/dracula.nix) overrides `pkgs.dracula-theme` (which sets `__structuredAttrs = true` and `strictDeps = true`, so metadata JSON files use `pkgs.writeText` rather than `passAsFile`) to generate Plasma 6 `metadata.json` for Plasma & Aurorae, strip duplicate `style22` blocks from `.svgz` files (including `widgets/tooltip.svgz`), swap `widgets/tabbar.svgz` for `libplasma`'s bottom-edge accent `tabbar.svg`, duplicate `Dracula-cursors/cursor.theme` as `index.theme`, keep the bundled 4K `background.jpg` wallpaper while dropping the legacy Qt5 SDDM theme, and style `SilentSDDM` in Dracula colors alongside `pkgs.papirus-icon-theme.override { color = "violet"; }` (`Papirus-Dark` with `violet` folders). `kde.panelLayout = "dock"` switches Plasma 6 to the two-panel top menu bar (Global Menu + Fuzzy Clock + System Tray) and centered floating `dodgewindows` bottom dock (used by `dracula`), `"left-dock"` switches to a top menu bar + bottom-anchored `dodgewindows` left dock dynamically sized to `screenHeight - 28` so it stops cleanly under the top bar without overlapping the top-left corner (used by `psion`), while `qogir` / `catppuccin-mocha` default to `"classic"` (36px bottom taskbar).
- **Packaged app themes over Stylix**: When a theme defines native `gtk` and/or `apps.{firefox,bat,fish,konsole,vscode}` attributes, [modules/home-manager/default.nix](../modules/home-manager/default.nix) disables the corresponding Stylix targets so official packaged themes take precedence while themes without packaged sets (`qogir`, `catppuccin-mocha`, `psion`) keep using Stylix automatically. Under `dracula`, native/official themes are used for GTK3/GTK4 (`Dracula`), Firefox (`dracula-dark-colorscheme`), Konsole, Fish (`Dracula Official`), `bat` (`Dracula`), and VS Code (`dracula-theme.theme-dracula`, keeping `settings.json` writable).
- **`Psion` on NixOS + Plasma 6**: [psion.nix](../modules/theme/themes/psion.nix) fetches `phob1an/psion` from `www.opencode.net`, installs the native Plasma 6 `psion` desktoptheme + Aurorae decoration (cleaning legacy `metadata.desktop` files and guarding `<style>` tags), `Psion.colors`, `Breeze` widget style, custom Fujiden storefront wallpaper ([psion-fujiden.jpg](../modules/theme/wallpapers/psion-fujiden.jpg)), `gruvbox-dark-medium` Base16 scheme, `Buuf-Plasma` icons (`phob1an/buuf-icons-for-plasma`, sparse-checked without raw `.xcf` assets) joined with `Papirus-Dark` (`palebrown`) fallback via `Inherits=Papirus-Dark,breeze-dark,hicolor`, and `breeze_cursors`. [hosts/nixos/system/desktop/kde.nix](../hosts/nixos/system/desktop/kde.nix) also supports `sddm.type = "custom"` alongside `SilentSDDM` so `psion` uses `qylock`'s `clockwork-tape` SDDM theme (fetched via sparse checkout) with a `test-sddm-clockwork` live preview command, `kde.panelLayout = "left-dock"`, and 4px vertical margins in `panel-background.svg` so Fuzzy Clock matches the 28px top bar height.
- **SDDM drop-in precedence**: [hosts/nixos/system/desktop/kde.nix](../hosts/nixos/system/desktop/kde.nix) writes `/etc/sddm.conf.d/zz-theme.conf` so NixOS's active theme overrides any stale `/etc/sddm.conf.d/kde_settings.conf` created by `sddm-kcm` (which otherwise wins over `00-nixos.conf`).
- **Fontconfig, GRUB & Stylix-managed apps**: `stylix.targets.fontconfig.enable = false;` keeps [hosts/nixos/system/fonts.nix](../hosts/nixos/system/fonts.nix) as the single source of truth, `stylix.targets.grub.enable = false;` preserves `sleek-grub-theme` in [hosts/nixos/system/boot/efi.nix](../hosts/nixos/system/boot/efi.nix), Firefox and Fish are themed by Stylix with the Firefox profile preserved in [browsers.nix](../modules/home-manager/programs/browsers.nix), Zen Browser and VS Code are skipped (`stylix.targets.zen-browser.enable = false;`, `stylix.targets.vscode.enable = false;`) so their profiles and `~/.config/Code/User/settings.json` stay unmanaged, and `backupFileExtension = "hm-backup"` is set in [flake.nix](../flake.nix).
- **GTK / Firefox UI font sizing vs KDE Plasma**: Stylix defaults `stylix.fonts.sizes.applications` to `12`pt (writing `gtk-font-name=Noto Sans 12` and scaling Firefox chrome larger than KDE Plasma's `10`pt UI). Setting `stylix.fonts.sizes` (`applications`, `desktop`, `popups`, `terminal`) to `10` in [modules/theme/default.nix](../modules/theme/default.nix) matches KDE Plasma's 10pt UI across GTK apps and Firefox chrome, while `stylix.targets.firefox.fonts.override.sizes.applications = 12;` in [modules/home-manager/default.nix](../modules/home-manager/default.nix) keeps Firefox web page body text at 16px (`floor(12 * 4/3 + 0.5)`).
