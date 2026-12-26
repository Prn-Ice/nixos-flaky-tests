let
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

  mkNothingSidePanel = location: widgets: {
    inherit location widgets;
    height = 220;
    lengthMode = "custom";
    alignment = "center";
    floating = true;
    hiding = "windowsgobelow";
    extraSettings = ''
      const nothingSideLength = screenGeometry(panel.screen >= 0 ? panel.screen : 0).height - 96;
      panel.minimumLength = nothingSideLength;
      panel.maximumLength = nothingSideLength;
    '';
  };
in
{
  inherit defaultLaunchers defaultSystemTray;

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

    irixium = [
      {
        location = "bottom";
        height = 60;
        lengthMode = "custom";
        alignment = "center";
        floating = false;
        hiding = "normalpanel";
        extraSettings = ''
          const irixiumLength = Math.round(screenGeometry(panel.screen >= 0 ? panel.screen : 0).width * 5 / 8);
          panel.minimumLength = irixiumLength;
          panel.maximumLength = irixiumLength;
        '';
        widgets = [
          "org.kde.plasma.kickoff"
          {
            name = "org.kde.plasma.quicklaunch";
            config.General = {
              launcherUrls = [
                "file:///etc/profiles/per-user/prnice/share/applications/firefox.desktop"
                "file:///run/current-system/sw/share/applications/org.kde.dolphin.desktop"
                "file:///run/current-system/sw/share/applications/org.kde.konsole.desktop"
              ];
              maxSectionCount = 1;
            };
          }
          "org.kde.plasma.panelspacer"
          {
            name = "org.kde.plasma.taskmanager";
            config.General = {
              forceStripes = true;
              launchers = "";
              maxStripes = 2;
              onlyGroupWhenFull = false;
            };
          }
          "org.kde.plasma.panelspacer"
          "org.kde.plasma.pager"
          "org.kde.plasma.marginsseparator"
          defaultSystemTray
          "org.kde.plasma.marginsseparator"
          {
            name = "org.kde.plasma.analogclock";
            config.General.showSecondHand = true;
          }
        ];
      }
    ];

    nothing = [
      topBar
      {
        location = "bottom";
        height = 48;
        lengthMode = "fit";
        alignment = "center";
        floating = true;
        hiding = "dodgewindows";
        widgets = dockWidgets ++ [ "org.kde.plasma.pager" ];
      }
      (mkNothingSidePanel "left" [
        {
          name = "org.kde.plasma.analogclock";
          config.General.showSecondHand = true;
        }
        "org.kde.plasma.systemmonitor.net"
        "org.kde.plasma.systemmonitor.memory"
        "org.kde.plasma.systemmonitor.cpu"
      ])
      (mkNothingSidePanel "right" [
        "org.kde.plasma.mediacontroller"
        "org.kde.plasma.weather"
        "org.kde.plasma.digitalclock"
        "org.kde.plasma.lock_logout"
      ])
    ];

    expose = [
      {
        location = "bottom";
        height = 38;
        lengthMode = "fill";
        floating = false;
        hiding = "normalpanel";
        widgets = [
          "org.kde.plasma.kickoff"
          "org.kde.plasma.marginsseparator"
          {
            name = "org.kde.plasma.taskmanager";
            config.General = {
              launchers = defaultLaunchers;
              onlyGroupWhenFull = false;
            };
          }
          defaultSystemTray
          "org.kde.plasma.digitalclock"
        ];
      }
    ];

    besot = [
      {
        location = "top";
        height = 32;
        lengthMode = "fill";
        floating = false;
        hiding = "normalpanel";
        widgets = [
          "org.kde.plasma.kickoff"
          {
            name = "org.kde.plasma.quicklaunch";
            config.General = {
              launcherUrls = [
                "file:///etc/profiles/per-user/prnice/share/applications/firefox.desktop"
                "file:///run/current-system/sw/share/applications/org.kde.dolphin.desktop"
                "file:///run/current-system/sw/share/applications/org.kde.konsole.desktop"
                "file:///run/current-system/sw/share/applications/systemsettings.desktop"
              ];
              maxSectionCount = 1;
            };
          }
          {
            name = "org.kde.plasma.taskmanager";
            config.General.launchers = [ ];
          }
          "org.kde.plasma.pager"
          defaultSystemTray
          "org.kde.plasma.digitalclock"
        ];
      }
    ];
  };
}
