{
  config,
  lib,
  pkgs,
  ...
}:
let
  kdeTheme = config.my.themeConfig.kde;
in
{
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
    sddm = {
      enable = true;
      wayland.enable = true;
      settings.General.DisplayServer = "wayland";
      enableHidpi = true;
      theme = kdeTheme.sddm.theme;
      extraPackages = with pkgs.kdePackages; [
        qtsvg
        qt5compat
      ];
    };
    defaultSession = "plasma";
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

      kdeTheme.sddm.package
    ]
    ++ kdeTheme.packages;
}
