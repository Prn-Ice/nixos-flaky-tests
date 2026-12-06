{ pkgs, ... }:
let
  layanKde = pkgs.callPackage ../../home-manager/programs/pkgs/layan-kde { };
in
{
  polarity = "dark";

  # Derived from vinceliuice/Layan-kde color-schemes/Layan.colors
  base16Scheme = {
    base00 = "212329";
    base01 = "31313a";
    base02 = "36393e";
    base03 = "666870";
    base04 = "999999";
    base05 = "eaeaea";
    base06 = "f4f4f4";
    base07 = "ffffff";
    base08 = "f25056";
    base09 = "ff9e64";
    base0A = "f7c15b";
    base0B = "4eb862";
    base0C = "42a5f5";
    base0D = "5657f5";
    base0E = "e040fb";
    base0F = "4285f4";
  };

  wallpaper = "${layanKde}/share/wallpapers/Layan/contents/images/2560x1440.png";

  cursor = {
    package = pkgs.layan-cursors;
    name = "layan-cursors";
    size = 24;
  };

  icons = {
    package = pkgs.tela-icon-theme;
    dark = "Tela-purple-dark";
    light = "Tela-purple-light";
  };

  kde = {
    packages = [ layanKde ];
    plasmaTheme = "Layan";
    colorScheme = "Layan";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "Layan";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__Layan";
    };
    sddm = {
      theme = "Layan";
      package = layanKde;
    };
  };
}
