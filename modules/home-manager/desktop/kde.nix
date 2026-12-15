{
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  hasTheme = osConfig.my.theme != null;
  theme = osConfig.my.themeConfig;
  konsoleTheme = theme.apps.konsole or null;
  panelLayout = theme.kde.panelLayout or "classic";
  inherit (import ./kde-panels.nix) panelLayouts;
  karousel = pkgs.kdePackages.karousel.overrideAttrs {
    version = "0.18";
    src = pkgs.fetchFromGitHub {
      owner = "peterfajdiga";
      repo = "karousel";
      rev = "v0.18";
      hash = "sha256-+aaQXQFN/F6UEjfnuF85xcRZifTRJa35HHl3OkRgpjs=";
    };
    postPatch = ''
      patchShebangs run-ts.sh
      substituteInPlace Makefile \
        --replace-fail "build: lint test" "build: test" \
        --replace-fail "pnpm exec tsc" "tsc"
      substituteInPlace run-ts.sh \
        --replace-fail "pnpm exec tsc" "tsc"
    '';
  };
in
{
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

  home.packages = [
    karousel
    pkgs.kwin-script-geometry-change
    (pkgs.callPackage ../programs/pkgs/plasmavantage { })
  ];

  # Let plasma-manager and Kvantum own KDE styling while Stylix themes GTK/CLI apps.
  xdg.configFile."Kvantum/kvantum.kvconfig" = lib.mkIf ((theme.kde.kvantumTheme or null) != null) {
    text = ''
      [General]
      theme=${theme.kde.kvantumTheme}
    '';
  };

  programs.plasma = {
    enable = true;
    overrideConfig = false;

    workspace =
      if hasTheme then
        {
          theme = theme.kde.plasmaTheme;
          colorScheme = theme.kde.colorScheme;
          widgetStyle = theme.kde.widgetStyle;
          windowDecorations = theme.kde.windowDecorations;
          iconTheme = theme.icons.${theme.polarity};
          cursor = {
            inherit (theme.cursor) size;
            theme = theme.cursor.name;
          };
          wallpaper = theme.wallpaper;
        }
      else
        {
          lookAndFeel = "org.kde.breezedark.desktop";
          theme = "default";
          colorScheme = "BreezeDark";
          widgetStyle = "breeze";
          windowDecorations = {
            library = "org.kde.breeze";
            theme = "Breeze";
          };
          iconTheme = "breeze-dark";
          cursor = {
            size = 24;
            theme = "breeze_cursors";
          };
        };

    kscreenlocker.appearance.wallpaper = lib.mkIf hasTheme theme.wallpaper;
    desktop.widgets = theme.kde.desktopWidgets or [ ];
    panels = panelLayouts.${panelLayout};

    kwin.effects = {
      wobblyWindows.enable = true;
      dimInactive.enable = true;
      dimAdminMode.enable = true;
    };

    configFile.kwinrc = {
      Plugins = {
        karouselEnabled = true;
        kwin4_effect_geometry_changeEnabled = true;
      };
      Script-karousel = {
        gapsInnerHorizontal = 8;
        gapsInnerVertical = 8;
        gapsOuterTop = 8;
        gapsOuterLeft = 8;
        gapsOuterRight = 8;
        gapsOuterBottom = if (panelLayout == "dock" || panelLayout == "nothing") then 22 else 8;
        windowRules = builtins.toJSON [
          {
            class = "(org\\.kde\\.)?plasmashell";
            tile = false;
          }
          {
            class = "(org\\.kde\\.)?polkit-kde-authentication-agent-1";
            tile = false;
          }
          {
            class = "(org\\.kde\\.)?kded6";
            tile = false;
          }
          {
            class = "(org\\.kde\\.)?kcalc";
            tile = false;
          }
          {
            class = "(org\\.kde\\.)?kfind";
            tile = true;
          }
          {
            class = "(org\\.kde\\.)?kruler";
            tile = false;
          }
          {
            class = "(org\\.kde\\.)?krunner";
            tile = false;
          }
          {
            class = "(org\\.kde\\.)?yakuake";
            tile = false;
          }
          {
            class = "kando";
            tile = false;
          }
          {
            class = "wl-copy|wl-paste";
            caption = "wl-clipboard";
            tile = false;
          }
          {
            class = "steam";
            caption = "Steam Big Picture Mode";
            tile = false;
          }
          {
            class = "zoom";
            caption = "Zoom Cloud Meetings|zoom|zoom <2>";
            tile = false;
          }
          {
            class = "jetbrains-.*";
            caption = "splash";
            tile = false;
          }
          {
            class = "jetbrains-.*";
            caption = "Unstash Changes|Paths Affected by stash@.*";
            tile = true;
          }
          {
            class = "Emulator";
            tile = false;
          }
        ];
      }
      // (theme.kde.karousel or { });
    };
  };

  programs.konsole = lib.mkIf (konsoleTheme != null) {
    enable = true;
    customColorSchemes.${konsoleTheme.name} = konsoleTheme.colorScheme;
    defaultProfile = konsoleTheme.name;
    profiles.${konsoleTheme.name} = {
      colorScheme = konsoleTheme.name;
      font = {
        name = "JetBrainsMono Nerd Font";
        size = 10;
      };
    };
  };
}
// lib.optionalAttrs hasTheme {
  stylix.targets = {
    kde.enable = false;
    gnome.enable = false;
    qt.enable = false;
  };
}
