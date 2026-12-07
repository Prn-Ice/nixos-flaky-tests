{ pkgs, themeLib, ... }:
let
  orchisSrc = pkgs.fetchFromGitHub {
    owner = "vinceliuice";
    repo = "Orchis-kde";
    rev = "b2a96919eee40264e79db402b915f926436100ad";
    hash = "sha256-mO1AVrnXNdg3Rftj0cQWef/RrBgSDy5kaMHagwKywEo=";
  };

  auroraeMetadata = themeLib.mkAuroraeMetadata {
    id = "Orchis-dark";
  };

  plasmaMetadata = themeLib.mkPlasmaMetadata {
    id = "Orchis-dark";
    description = "Orchis dark Plasma theme";
  };

  orchisKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "orchis-kde";
    version = "0-unstable-2025-10-18";
    src = orchisSrc;
    nativeBuildInputs = [ pkgs.perl ];
    passAsFile = [
      "auroraeMetadata"
      "plasmaMetadata"
    ];
    inherit auroraeMetadata plasmaMetadata;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/Kvantum/OrchisDark $out/share/color-schemes $out/share/wallpapers
      cp -r plasma/desktoptheme/Orchis-dark $out/share/plasma/desktoptheme/Orchis-dark
      cp -r plasma/desktoptheme/icons $out/share/plasma/desktoptheme/Orchis-dark/icons
      cp -r aurorae/Orchis-dark $out/share/aurorae/themes/Orchis-dark
      cp Kvantum/Orchis/OrchisDark.kvconfig $out/share/Kvantum/OrchisDark/OrchisDark.kvconfig
      cp Kvantum/Orchis/OrchisDark.svg $out/share/Kvantum/OrchisDark/OrchisDark.svg
      cp color-schemes/OrchisDark.colors $out/share/color-schemes/OrchisDark.colors
      cp -r wallpaper/Orchis $out/share/wallpapers/Orchis
      chmod -R u+w $out/share
      cp "$auroraeMetadataPath" $out/share/aurorae/themes/Orchis-dark/metadata.json
      cp "$plasmaMetadataPath" $out/share/plasma/desktoptheme/Orchis-dark/metadata.json
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/Orchis-dark"}
      runHook postInstall
    '';
  };

  orchisBase16 = {
    scheme = "Orchis Dark";
    author = "vinceliuice (Orchis-kde)";
    base00 = "212121";
    base01 = "2c2c2c";
    base02 = "3c3c3c";
    base03 = "666666";
    base04 = "b0b0b0";
    base05 = "dedede";
    base06 = "f5f5f5";
    base07 = "ffffff";
    base08 = "f44336";
    base09 = "ff9800";
    base0A = "ffc107";
    base0B = "4caf50";
    base0C = "00bcd4";
    base0D = "5c9ce6";
    base0E = "ab47bc";
    base0F = "e91e63";
  };
in
{
  polarity = "dark";

  base16Scheme = orchisBase16;
  wallpaper = "${orchisKde}/share/wallpapers/Orchis/contents/images/3840x2560.jpg";

  cursor = {
    package = pkgs.kdePackages.breeze;
    name = "breeze_cursors";
    size = 24;
  };

  icons = {
    package = pkgs.tela-icon-theme;
    dark = "Tela-dark";
    light = "Tela-light";
  };

  gtk = {
    package = pkgs.orchis-theme;
    name = "Orchis-Dark";
  };

  kde = {
    panelLayout = "dock";
    packages = [ orchisKde ];
    plasmaTheme = "Orchis-dark";
    colorScheme = "OrchisDark";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "OrchisDark";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__Orchis-dark";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#212121";
      surface = "#2c2c2c";
      fg = "#dedede";
      accent = "#5c9ce6";
      accentFg = "#212121";
      dateColor = "#5c9ce6";
    };
  };
}
