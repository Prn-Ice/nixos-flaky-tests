{ pkgs, themeLib, ... }:
let
  graphiteSrc = pkgs.fetchFromGitHub {
    owner = "vinceliuice";
    repo = "Graphite-kde-theme";
    rev = "5eb5020c327e133ff147cf1f47b5ab2807f11ae3";
    hash = "sha256-M/5XdWcMQRhFl1Hm8c0S9TKb0EoGTaJAuySl7LRNDos=";
  };

  graphiteGtk = pkgs.graphite-gtk-theme.override { colorVariants = [ "dark" ]; };

  graphiteKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "graphite-kde";
    version = "0-unstable-2026-08-23";
    src = graphiteSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme/Graphite-dark $out/share/aurorae/themes $out/share/Kvantum/GraphiteDark $out/share/color-schemes $out/share/wallpapers
      # Graphite-dark omits dialogs/icons from its folder and inherits them from Graphite.
      cp -r plasma/desktoptheme/Graphite/* $out/share/plasma/desktoptheme/Graphite-dark/
      cp -rf plasma/desktoptheme/Graphite-dark/* $out/share/plasma/desktoptheme/Graphite-dark/
      cp -r aurorae/Graphite-dark $out/share/aurorae/themes/Graphite-dark
      cp Kvantum/Graphite/GraphiteDark.kvconfig $out/share/Kvantum/GraphiteDark/GraphiteDark.kvconfig
      cp Kvantum/Graphite/GraphiteDark.svg $out/share/Kvantum/GraphiteDark/GraphiteDark.svg
      cp color-schemes/GraphiteDark.colors $out/share/color-schemes/GraphiteDark.colors
      cp -r wallpaper/Graphite-dark $out/share/wallpapers/Graphite-dark
      chmod -R u+w $out/share
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/Graphite-dark"}
      runHook postInstall
    '';
  };

  graphiteBase16 = {
    scheme = "Graphite Dark";
    author = "vinceliuice (Graphite-kde-theme)";
    base00 = "1e1e1e";
    base01 = "2c2c2c";
    base02 = "3c3c3c";
    base03 = "666666";
    base04 = "a6a6a6";
    base05 = "e0e0e0";
    base06 = "efefef";
    base07 = "ffffff";
    base08 = "e06c75";
    base09 = "d19a66";
    base0A = "e5c07b";
    base0B = "98c379";
    base0C = "56b6c2";
    base0D = "9e9e9e";
    base0E = "c678dd";
    base0F = "be5046";
  };
in
{
  polarity = "dark";

  base16Scheme = graphiteBase16;
  wallpaper = "${graphiteKde}/share/wallpapers/Graphite-dark/contents/images/3840x2160.jpg";

  cursor = {
    package = pkgs.graphite-cursors;
    name = "graphite-dark";
    size = 24;
  };

  icons = {
    package = pkgs.tela-icon-theme;
    dark = "Tela-grey-dark";
    light = "Tela-grey-light";
  };

  gtk = {
    package = graphiteGtk;
    name = "Graphite-Dark";
  };

  kde = {
    panelLayout = "dock";
    packages = [ graphiteKde ];
    plasmaTheme = "Graphite-dark";
    colorScheme = "GraphiteDark";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "GraphiteDark";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__Graphite-dark";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#1e1e1e";
      surface = "#2c2c2c";
      fg = "#e0e0e0";
      accent = "#e0e0e0";
      accentFg = "#1e1e1e";
      dateColor = "#a6a6a6";
    };
  };
}
