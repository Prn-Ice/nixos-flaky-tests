{
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  theme = osConfig.my.themeConfig;
  konsoleTheme = theme.apps.konsole or null;
  panelLayout = theme.kde.panelLayout or "classic";
  defaultLaunchers = [
    "applications:firefox.desktop"
    "applications:systemsettings.desktop"
    "preferred://filemanager"
  ];
  defaultSystemTray = {
    systemTray.items = {
      extra = [
        "org.kde.plasma.brightness"
        "org.kde.plasma.cameraindicator"
        "org.kde.plasma.notifications"
        "org.kde.plasma.battery"
        "org.kde.plasma.devicenotifier"
        "org.kde.plasma.mediacontroller"
        "org.kde.plasma.clipboard"
        "org.kde.plasma.manage-inputmethod"
        "org.kde.plasma.keyboardindicator"
        "org.kde.plasma.bluetooth"
        "org.kde.plasma.volume"
        "org.kde.kscreen"
        "org.kde.plasma.printmanager"
        "org.kde.plasma.networkmanagement"
        "org.kde.plasma.keyboardlayout"
        "org.kde.plasma.weather"
        "com.gitlab.scias.plasmavantage"
        "org.kde.kdeconnect"
        "org.kde.plasma.dwellclicker"
      ];
      hidden = [
        "chrome_status_icon_1"
        "openrgb"
        "com.gitlab.scias.plasmavantage"
        "tray-id"
      ];
    };
  };
  topBar = {
    location = "top";
    height = 28;
    lengthMode = "fill";
    floating = false;
    hiding = "normalpanel";
    widgets = [
      "org.kde.plasma.kickoff"
      {
        appMenu.compactView = false;
      }
      "org.kde.plasma.panelspacer"
      "org.kde.plasma.fuzzyclock"
      "org.kde.plasma.panelspacer"
      defaultSystemTray
    ];
  };
  dockWidgets = [
    {
      iconTasks.launchers = defaultLaunchers;
    }
    "org.kde.plasma.trash"
  ];
  panelLayouts = {
    classic = [
      {
        location = "bottom";
        height = 36;
        floating = false;
        widgets = [
          "org.kde.plasma.kickoff"
          "org.kde.plasma.pager"
          {
            iconTasks.launchers = defaultLaunchers;
          }
          "org.kde.plasma.marginsseparator"
          defaultSystemTray
          "org.kde.plasma.fuzzyclock"
          "org.kde.plasma.showdesktop"
        ];
      }
    ];

    dock = [
      topBar
      {
        location = "bottom";
        height = 48;
        lengthMode = "fit";
        alignment = "center";
        floating = true;
        hiding = "dodgewindows";
        widgets = dockWidgets;
      }
    ];

    left-dock = [
      topBar
      {
        location = "left";
        height = 48;
        lengthMode = "custom";
        alignment = "right";
        floating = false;
        hiding = "dodgewindows";
        # Stop right below the 28px top bar so the left dock never overlaps the top-left corner.
        extraSettings = ''
          const leftDockLength = screenGeometry(panel.screen >= 0 ? panel.screen : 0).height - 28;
          panel.minimumLength = leftDockLength;
          panel.maximumLength = leftDockLength;
        '';
        widgets = dockWidgets;
      }
    ];
  };
in
{
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

  home.packages = [
    (pkgs.callPackage ../programs/pkgs/plasmavantage { })
  ];

  # Let plasma-manager and Kvantum own KDE styling while Stylix themes GTK/CLI apps.
  stylix.targets = {
    kde.enable = false;
    gnome.enable = false;
    qt.enable = false;
  };

  xdg.configFile."Kvantum/kvantum.kvconfig" = lib.mkIf ((theme.kde.kvantumTheme or null) != null) {
    text = ''
      [General]
      theme=${theme.kde.kvantumTheme}
    '';
  };

  programs.plasma = {
    enable = true;
    overrideConfig = false;

    workspace = {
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
    };

    kscreenlocker.appearance.wallpaper = theme.wallpaper;
    panels = panelLayouts.${panelLayout};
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
