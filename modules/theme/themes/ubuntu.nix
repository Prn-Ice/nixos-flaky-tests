{ pkgs, themeLib, ... }:
let
  # Official Ubuntu signature aubergine/orange dark wallpaper (Resolute / 26.04 tree)
  ubuntuWallpaper = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/twinysam/ubuntu-wallpapers/7549e8850bbfd8dc88373f8a748ab723b9d2447a/warty-final-ubuntu.png";
    hash = "sha256-eknnFvIhyj0E75iI7ITJ1saLZnOl2rIv9NFbPHG640E=";
  };
in
{
  polarity = "dark";

  base16Scheme = {
    scheme = "Yaru Dark";
    author = "Canonical Yaru";
    base00 = "2c2c2c";
    base01 = "383838";
    base02 = "464646";
    base03 = "7a7a7a";
    base04 = "b3b3b3";
    base05 = "f7f7f7";
    base06 = "ffffff";
    base07 = "ffffff";
    base08 = "c7162b";
    base09 = "e95420";
    base0A = "f99b11";
    base0B = "0e8420";
    base0C = "38b44a";
    base0D = "e95420";
    base0E = "77216f";
    base0F = "924d8b";
  };

  wallpaper = "${ubuntuWallpaper}";

  cursor = {
    package = pkgs.yaru-theme;
    name = "Yaru";
    size = 24;
  };

  icons = {
    package = pkgs.yaru-theme;
    dark = "Yaru-dark";
    light = "Yaru";
  };

  gtk = {
    name = "Yaru-dark";
    package = pkgs.yaru-theme;
  };

  fonts = {
    sansSerif = {
      package = pkgs.ubuntu-sans;
      name = "Ubuntu Sans";
    };
    monospace = {
      package = pkgs.ubuntu-sans-mono;
      name = "Ubuntu Sans Mono";
    };
  };

  gnome = {
    shellTheme = "Yaru-dark";
    packages = with pkgs; [
      yaru-theme
      ubuntu-sans
      ubuntu-sans-mono
      gnomeExtensions.dash-to-dock
    ];
    extensions = [
      "dash-to-dock@micxgx.gmail.com"
    ];
    dconf = {
      "org/gnome/shell/extensions/user-theme".name = "Yaru-dark";

      # gtk-theme, icon-theme, cursor-theme, cursor-size, and font-name are
      # already populated in dconf by Home Manager's gtk3 module.
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        accent-color = "orange";
        document-font-name = "Ubuntu Sans 10";
        monospace-font-name = "Ubuntu Sans Mono 10";
      };

      "org/gnome/desktop/wm/preferences" = {
        button-layout = "appmenu:minimize,maximize,close";
        titlebar-font = "Ubuntu Sans Bold 11";
      };

      "org/gnome/desktop/sound".theme-name = "Yaru";

      "org/gnome/desktop/background" = {
        picture-uri = "file://${ubuntuWallpaper}";
        picture-uri-dark = "file://${ubuntuWallpaper}";
        picture-options = "zoom";
        primary-color = "#2c001e";
      };

      "org/gnome/desktop/screensaver" = {
        picture-uri = "file://${ubuntuWallpaper}";
        picture-uri-dark = "file://${ubuntuWallpaper}";
        picture-options = "zoom";
        primary-color = "#2c001e";
      };

      "org/gnome/shell/extensions/dash-to-dock" = {
        dock-position = "LEFT";
        extend-height = true;
        dock-fixed = false;
        autohide = true;
        intellihide = true;
        intellihide-mode = "ALL_WINDOWS";
        dash-max-icon-size = 48;
        transparency-mode = "FIXED";
        background-opacity = 0.8;
        custom-background-color = true;
        background-color = "#1d1d1d";
        running-indicator-style = "DOTS";
        custom-theme-customize-running-dots = true;
        custom-theme-running-dots-color = "#e95420";
        custom-theme-running-dots-border-color = "#e95420";
        show-apps-at-top = false;
        show-trash = true;
        show-mounts = true;
        click-action = "focus-or-previews";
        disable-overview-on-startup = true;
        # Keep Super+1..9 dedicated to PaperWM window switching
        hot-keys = false;
      };
    };
  };

  kde = {
    panelLayout = "left-dock";
    packages = with pkgs; [
      yaru-theme
      ubuntu-sans
      ubuntu-sans-mono
    ];
    plasmaTheme = "default";
    colorScheme = "BreezeDark";
    widgetStyle = "breeze";
    kvantumTheme = null;
    windowDecorations = {
      library = "org.kde.breeze";
      theme = "Breeze";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#2c001e";
      surface = "#2c2c2c";
      border = "#464646";
      fg = "#f7f7f7";
      accent = "#e95420";
    };
  };
}
