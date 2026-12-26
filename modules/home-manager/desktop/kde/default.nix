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
  inherit (import ./panels.nix) panelLayouts;
in
{
  imports = [
    inputs.plasma-manager.homeModules.plasma-manager
    ./karousel.nix
  ];

  home.packages = [
    pkgs.kwin-script-geometry-change
    (pkgs.callPackage ../../programs/pkgs/plasmavantage { })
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

    powerdevil = {
      AC = {
        powerProfile = "balanced";
      };
      battery = {
        powerProfile = "powerSaving";
        whenSleepingEnter = "standbyThenHibernate";
        dimDisplay.idleTimeout = 120;
        turnOffDisplay = {
          idleTimeout = 300;
          idleTimeoutWhenLocked = 60;
        };
      };
      lowBattery = {
        autoSuspend.action = "hibernate";
        whenSleepingEnter = "standbyThenHibernate";
      };
      batteryLevels = {
        lowLevel = 15;
        criticalLevel = 10;
        criticalAction = "shutDown";
      };
    };

    kwin.effects = {
      wobblyWindows.enable = true;
      dimInactive.enable = true;
      dimAdminMode.enable = true;
    };

    configFile.kwinrc.Plugins.kwin4_effect_geometry_changeEnabled = true;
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
