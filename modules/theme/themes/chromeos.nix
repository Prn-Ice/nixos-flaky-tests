{ pkgs, themeLib, ... }:
let
  chromeosSrc = pkgs.fetchFromGitHub {
    owner = "vinceliuice";
    repo = "ChromeOS-kde";
    rev = "f3c111ad412ecd81aecb3592cee2f9c1bf67cc86";
    hash = "sha256-/5fkLZjoUPfJKaRoFlhlhorngKPc2A8MTuxQehvHSp0=";
  };

  chromeosKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "chromeos-kde";
    version = "0-unstable-2025-10-25";
    src = chromeosSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/Kvantum $out/share/color-schemes $out/share/wallpapers
      cp -r plasma/desktoptheme/ChromeOS $out/share/plasma/desktoptheme/ChromeOS
      cp -r aurorae/ChromeOS-dark $out/share/aurorae/themes/ChromeOS-dark
      cp -r Kvantum/ChromeOS-dark $out/share/Kvantum/ChromeOS-dark
      cp color-schemes/ChromeOSDark.colors $out/share/color-schemes/ChromeOSDark.colors
      cp -r wallpaper/ChromeOS-dark $out/share/wallpapers/ChromeOS-dark
      chmod -R u+w $out/share
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/ChromeOS"}
      runHook postInstall
    '';
  };

  chromeosBase16 = {
    scheme = "ChromeOS Dark";
    author = "vinceliuice (ChromeOS-kde)";
    base00 = "202124";
    base01 = "292a2d";
    base02 = "3c4043";
    base03 = "5f6368";
    base04 = "9aa0a6";
    base05 = "e8eaed";
    base06 = "f1f3f4";
    base07 = "ffffff";
    base08 = "f28b82";
    base09 = "fbbc04";
    base0A = "fdd663";
    base0B = "81c995";
    base0C = "78d9ec";
    base0D = "8ab4f8";
    base0E = "c58af9";
    base0F = "ff8bcb";
  };
in
{
  polarity = "dark";

  base16Scheme = chromeosBase16;
  wallpaper = "${chromeosKde}/share/wallpapers/ChromeOS-dark/contents/images/2560x1440.jpg";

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
    panelLayout = "dock";
    packages = [ chromeosKde ];
    plasmaTheme = "ChromeOS";
    colorScheme = "ChromeOSDark";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "ChromeOS-dark";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__ChromeOS-dark";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#202124";
      surface = "#292a2d";
      fg = "#e8eaed";
      accent = "#8ab4f8";
      accentFg = "#202124";
      dateColor = "#8ab4f8";
    };
  };
}
