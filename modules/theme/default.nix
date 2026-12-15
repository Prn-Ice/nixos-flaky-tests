{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  themeMeta = import ./lib.nix;
  themeLib = themeMeta.mkHelpers { inherit lib pkgs; };
  themes = builtins.listToAttrs (
    map (name: {
      inherit name;
      value = import (./themes + "/${name}.nix") { inherit inputs pkgs themeLib; };
    }) themeMeta.themeNames
  );
  hasTheme = config.my.theme != null;
  theme = if hasTheme then themes.${config.my.theme} else { };
in
{
  options.my = {
    desktop = lib.mkOption {
      type = lib.types.enum [
        "kde"
        "gnome"
      ];
      default = "kde";
      description = "Active desktop environment profile.";
    };

    theme = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum (builtins.attrNames themes));
      default = "qogir";
      description = "Active system and desktop theme (null for stock desktop defaults).";
    };

    themeConfig = lib.mkOption {
      type = lib.types.attrs;
      internal = true;
      readOnly = true;
      default = theme;
      description = "Resolved configuration attribute set for the active theme.";
    };
  };

  config = lib.mkIf hasTheme {
    stylix = {
      enable = true;
      autoEnable = true;
      enableReleaseChecks = false;
      # Avoid rebuilding gnome-shell from source when targeting GNOME.
      overlays.enable = false;

      polarity = theme.polarity;
      base16Scheme = theme.base16Scheme;
      image = theme.wallpaper;
      cursor = theme.cursor;

      icons = {
        enable = true;
        inherit (theme.icons) package dark light;
      };

      fonts = {
        serif = {
          package = pkgs.noto-fonts;
          name = "Noto Serif";
        };
        sansSerif =
          theme.fonts.sansSerif or {
            package = pkgs.noto-fonts;
            name = "Noto Sans";
          };
        monospace =
          theme.fonts.monospace or {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font";
          };
        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Color Emoji";
        };
        # Match KDE Plasma's default 10pt UI font instead of Stylix's 12pt default.
        sizes = {
          applications = 10;
          desktop = 10;
          popups = 10;
          terminal = 10;
        };
      };

      targets = {
        # Let hosts/nixos/system/fonts.nix stay the single source of truth for fontconfig.
        fontconfig.enable = false;
        # Keep sleek-grub-theme configured in hosts/nixos/system/boot/efi.nix.
        grub.enable = false;
        gnome.enable = config.my.desktop == "gnome" && ((theme.gnome.shellTheme or null) == null);
        qt.enable = config.my.desktop == "gnome";
      };
    };
  };
}
