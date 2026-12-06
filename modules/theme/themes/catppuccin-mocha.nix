{ pkgs, ... }:
let
  catppuccinKde = pkgs.catppuccin-kde.override {
    flavour = [ "mocha" ];
    accents = [ "mauve" ];
    winDecStyles = [ "modern" ];
  };
  catppuccinKvantum = pkgs.catppuccin-kvantum.override {
    variant = "mocha";
    accent = "mauve";
  };
  catppuccinSddm = pkgs.catppuccin-sddm.override {
    flavor = "mocha";
    accent = "mauve";
    font = "Noto Sans";
    loginBackground = true;
  };
in
{
  polarity = "dark";

  base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
  wallpaper = "${catppuccinSddm}/share/sddm/themes/catppuccin-mocha-mauve/backgrounds/wall.png";

  cursor = {
    package = pkgs.catppuccin-cursors.mochaMauve;
    name = "catppuccin-mocha-mauve-cursors";
    size = 24;
  };

  icons = {
    package = pkgs.papirus-icon-theme;
    dark = "Papirus-Dark";
    light = "Papirus-Light";
  };

  kde = {
    packages = [
      catppuccinKde
      catppuccinKvantum
    ];
    # Catppuccin KDE does not ship a Plasma desktoptheme; Breeze Dark adopts the color scheme.
    plasmaTheme = "breeze-dark";
    colorScheme = "CatppuccinMochaMauve";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "catppuccin-mocha-mauve";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__CatppuccinMocha-Modern";
    };
    sddm = {
      theme = "catppuccin-mocha-mauve";
      package = catppuccinSddm;
    };
  };
}
