{ pkgs, themeLib, ... }:
let
  suaveSrc = pkgs.fetchFromGitea {
    domain = "codeberg.org";
    owner = "Phobian347";
    repo = "Suave";
    rev = "7279c12830bfb1b6012aa89218fd7f378288ec3c";
    hash = "sha256-ud6gD0DWs/zuT4AaQCKyAlnbOmHJcJLb8d8JelxTPWU=";
  };

  suaveKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "suave-dark-kde";
    version = "0-unstable-2026-10-20";
    src = suaveSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/Kvantum $out/share/color-schemes $out/share/wallpapers
      cp -r DARK/desktoptheme/suavedark $out/share/plasma/desktoptheme/suavedark
      cp -r DARK/themes/suavedark $out/share/aurorae/themes/suavedark
      cp -r DARK/SuaveDark $out/share/Kvantum/SuaveDark
      rm -f "$out/share/Kvantum/SuaveDark/SuaveDark.kvconfig copy"
      cp DARK/SuaveDark.colors $out/share/color-schemes/SuaveDark.colors
      cp -r DARK/wallpapers/SuaveDark $out/share/wallpapers/SuaveDark
      chmod -R u+w $out/share
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/suavedark"}
      runHook postInstall
    '';
  };

  suaveSddm = pkgs.stdenvNoCC.mkDerivation {
    pname = "suave-dark-sddm";
    version = "2.0-unstable-2026-10-20";
    src = suaveSrc;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/sddm/themes
      cp -r DARK/sddm/themes/suavedark $out/share/sddm/themes/suavedark
      chmod -R u+w $out/share/sddm/themes/suavedark
      rm -f $out/share/sddm/themes/suavedark/theme.conf.user
      runHook postInstall
    '';
  };

  customSddm = themeLib.mkCustomSddm {
    theme = "suavedark";
    package = suaveSddm;
    testName = "test-sddm-suave";
  };

  suaveBase16 = {
    scheme = "SuaveDark";
    author = "phob1an (Suave)";
    base00 = "212224";
    base01 = "2a2e32";
    base02 = "333436";
    base03 = "67686c";
    base04 = "a5a6a8";
    base05 = "d9d9db";
    base06 = "ececee";
    base07 = "fcfcfc";
    base08 = "da4453";
    base09 = "f67400";
    base0A = "fdbc4b";
    base0B = "27ae60";
    base0C = "1abc9c";
    base0D = "3daee9";
    base0E = "9b59b6";
    base0F = "c3c3c5";
  };
in
{
  polarity = "dark";

  base16Scheme = suaveBase16;
  wallpaper = "${suaveKde}/share/wallpapers/SuaveDark/contents/images/3840x2160.png";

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

  kde = {
    panelLayout = "left-dock";
    packages = [
      suaveKde
      customSddm.testPackage
    ];
    plasmaTheme = "suavedark";
    colorScheme = "SuaveDark";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "SuaveDark";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__suavedark";
    };
    inherit (customSddm) sddm;
  };
}
