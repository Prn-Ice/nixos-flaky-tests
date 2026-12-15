{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  hasTheme = config.my.theme != null;
  themeConfig = config.my.themeConfig;
  kdeTheme = themeConfig.kde or null;
  useSilentSddm = hasTheme && ((kdeTheme.sddm.type or "silent") == "silent");
  useCustomSddm = hasTheme && ((kdeTheme.sddm.type or "silent") == "custom");
  sddmWallpaperName = lib.optionalString hasTheme (builtins.baseNameOf themeConfig.wallpaper);
  cursorTheme = if hasTheme then themeConfig.cursor.name else "breeze_cursors";
  cursorSize = if hasTheme then themeConfig.cursor.size else 24;
in
{
  imports = [ inputs.silentSDDM.nixosModules.default ];

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      kdePackages.xdg-desktop-portal-kde
    ];
    # there is some weirdness happening here
    # https://github.com/NixOS/nixpkgs/issues/160923
    xdgOpenUsePortal = true;
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  services.displayManager = {
    sddm = lib.mkMerge [
      {
        enable = true;
        settings.General.DisplayServer = "wayland";
        enableHidpi = true;
      }
      (lib.mkIf useCustomSddm {
        theme = kdeTheme.sddm.theme;
        wayland = {
          enable = true;
          compositor = "kwin";
        };
        extraPackages = (kdeTheme.sddm.extraPackages or [ ]) ++ [ kdeTheme.sddm.package ];
      })
    ];
    defaultSession = "plasma";
  };

  programs.silentSDDM = lib.mkIf useSilentSddm {
    enable = true;
    theme = kdeTheme.sddm.preset;
    backgrounds = {
      theme = themeConfig.wallpaper;
    };
    settings = lib.recursiveUpdate {
      LockScreen = {
        background = sddmWallpaperName;
        use-background-color = false;
      };
      LoginScreen = {
        background = sddmWallpaperName;
        use-background-color = false;
      };
    } (kdeTheme.sddm.settings or { });
    # Override module default (!config.services.xserver.enable) since xserver is enabled.
    wayland = {
      enable = true;
      compositor = "kwin";
    };
  };

  # Override any imperative /etc/sddm.conf.d/kde_settings.conf written by sddm-kcm
  environment.etc."sddm.conf.d/zz-theme.conf".text = ''
    [Theme]
    Current=${if hasTheme then config.services.displayManager.sddm.theme else "breeze"}
    CursorTheme=${cursorTheme}
    CursorSize=${toString cursorSize}
  '';

  systemd.services.display-manager.environment = {
    XCURSOR_PATH = "/run/current-system/sw/share/icons";
    XCURSOR_THEME = cursorTheme;
    XCURSOR_SIZE = toString cursorSize;
  };

  security.pam.services.sddm.fprintAuth = false;

  # Set cursor size for GTK apps on KDE
  # On KDE cursor size is 24; at 175% scale, 42px is 24px * 1.75
  environment.sessionVariables.XCURSOR_SIZE = "42";
  environment.variables.XCURSOR_SIZE = lib.mkForce "42";

  # Enable the KDE Plasma Desktop Environment.
  services.desktopManager.plasma6.enable = true;

  programs.kdeconnect.enable = true;

  environment.systemPackages =
    with pkgs;
    [
      kdePackages.yakuake
      kdePackages.krecorder
      kdePackages.kget
      kdePackages.dragon
      kdePackages.kdenlive
      kdePackages.spectacle
      kdePackages.filelight

      kdePackages.kcalc # Calculator
      kdePackages.kcharselect # Tool to select and copy special characters from all installed fonts
      kdePackages.kcolorchooser # A small utility to select a color
      kdePackages.kolourpaint # Easy-to-use paint program
      kdePackages.ksystemlog # KDE SystemLog Application
      kdePackages.sddm-kcm # Configuration module for SDDM
      kdiff3 # Compares and merges 2 or 3 files or directories
      kdePackages.isoimagewriter # Optional: Program to write hybrid ISO files onto USB disks
      kdePackages.partitionmanager # Optional Manage the disk devices, partitions and file systems on your computer
      hardinfo2 # System information and benchmarks for Linux systems
      haruna # Open source video player built with Qt/QML and libmpv
      wayland-utils # Wayland utilities
      wl-clipboard # Command-line copy/paste utilities for Wayland
      kdePackages.qtstyleplugin-kvantum
    ]
    ++ lib.optional useCustomSddm kdeTheme.sddm.package
    ++ lib.optional (
      hasTheme && (themeConfig.cursor.package or null) != null
    ) themeConfig.cursor.package
    ++ (if hasTheme then kdeTheme.packages else [ ]);
}
