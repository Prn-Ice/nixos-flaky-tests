{ lib, ... }:
{
  stylix.targets = {
    kde.enable = false;
    gnome.enable = true;
    gtk.enable = lib.mkDefault true;
    # NixOS-level stylix.targets.qt already configures Qt with gnome / adwaita-dark;
    # HM's Qt target only supports qtct and emits a warning when platform is gnome.
    qt.enable = false;
  };

  dconf.settings."org/gnome/shell".enabled-extensions = [
    "user-theme@gnome-shell-extensions.gcampax.github.com"
    "appindicatorsupport@rgcjonas.gmail.com"
  ];
}
