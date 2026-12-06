# GNOME desktop environment
# https://nixos.wiki/wiki/GNOME
{ pkgs, ... }:
{
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];
    # there is some weirdness happening here
    # https://github.com/NixOS/nixpkgs/issues/160923
    xdgOpenUsePortal = true;
  };

  services.xserver.enable = true;

  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  security.pam.services.gdm-fingerprint.fprintAuth = false;

  services.udev.packages = [ pkgs.gnome-settings-daemon ];

  environment.systemPackages = with pkgs; [
    gnome-tweaks
    gnomeExtensions.appindicator
    gnomeExtensions.user-themes
    wayland-utils
    wl-clipboard
  ];

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;
}
