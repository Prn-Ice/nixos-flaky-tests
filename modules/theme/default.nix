{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  themes = {
    qogir = import ./themes/qogir.nix { inherit pkgs; };
    catppuccin-mocha = import ./themes/catppuccin-mocha.nix { inherit pkgs; };
    dracula = import ./themes/dracula.nix { inherit inputs pkgs; };
    psion = import ./themes/psion.nix { inherit pkgs; };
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
      default = "qogir";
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
        gnome.enable = config.my.desktop == "gnome";
        qt.enable = config.my.desktop == "gnome";
      };
    };
  };
}
