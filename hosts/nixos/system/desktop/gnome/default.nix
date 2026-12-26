# GNOME desktop environment
# https://nixos.wiki/wiki/GNOME
{
  config,
  lib,
  pkgs,
  ...
}:
let
  gnomeTheme = config.my.themeConfig.gnome or { };
  localExtensions = pkgs.callPackage ./extensions { };
  paperwm = pkgs.callPackage ./paperwm.nix { };
  gsconnect = pkgs.callPackage ./gsconnect.nix { };
in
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

  # Match gsd-xsettings's 48px XWayland cursor size (2x for 166% fractional scaling)
  # so XWayland apps (Audacity, Wine/Proton games, etc.) don't shrink to Stylix's 24px env override.
  environment.sessionVariables.XCURSOR_SIZE = "48";
  environment.variables.XCURSOR_SIZE = lib.mkForce "48";

  services.udev.packages = [ pkgs.gnome-settings-daemon ];

  environment.systemPackages =
    (with pkgs; [
      gnome-tweaks
      gnomeExtensions.appindicator
      gnomeExtensions.clipboard-indicator
      gnomeExtensions.compiz-alike-magic-lamp-effect
      gnomeExtensions.compiz-windows-effect
      gnomeExtensions.ddterm
      gnomeExtensions.kando-integration
      gnomeExtensions.nonlinear-animation-is-all-you-need
      gnomeExtensions.user-themes
      lollypop
      wayland-utils
      wl-clipboard
    ])
    ++ localExtensions
    ++ [ paperwm ]
    ++ (gnomeTheme.packages or [ ]);

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;

  programs.kdeconnect = {
    enable = true;
    package = gsconnect;
  };
}
