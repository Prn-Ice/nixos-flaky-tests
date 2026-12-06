{
  config,
  lib,
  pkgs,
  ...
}:
let
  themes = {
    layan = import ./themes/layan.nix { inherit pkgs; };
    catppuccin-mocha = import ./themes/catppuccin-mocha.nix { inherit pkgs; };
  };
  theme = themes.${config.my.theme};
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
      type = lib.types.enum (builtins.attrNames themes);
      default = "layan";
      description = "Active system and desktop theme.";
    };

    themeConfig = lib.mkOption {
      type = lib.types.attrs;
      internal = true;
      readOnly = true;
      default = theme;
      description = "Resolved configuration attribute set for the active theme.";
    };
  };

  config = {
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
        sansSerif = {
          package = pkgs.noto-fonts;
          name = "Noto Sans";
        };
        monospace = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Color Emoji";
        };
      };

      targets = {
        # Let hosts/nixos/system/fonts.nix stay the single source of truth for fontconfig.
        fontconfig.enable = false;
        # Keep sleek-grub-theme configured in hosts/nixos/system/boot/efi.nix.
        grub.enable = false;
        gnome.enable = config.my.desktop == "gnome";
        qt.enable = config.my.desktop == "gnome";
      };
    };
  };
}
