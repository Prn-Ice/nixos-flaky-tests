{ pkgs, themeLib, ... }:
let
  besotSrc = pkgs.fetchFromGitLab {
    domain = "www.opencode.net";
    owner = "phob1an";
    repo = "besot";
    rev = "c0388230ab98501efa8aea007a1e8f6f0d689148";
    hash = "sha256-c25OvWDU2mfUKkidDNm0C1tc2aJa2dNOaD6hkZYZsYg=";
  };

  besotKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "besot-kde";
    version = "0-unstable-2026-06-30";
    src = besotSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/Kvantum $out/share/color-schemes $out/share/wallpapers
      cp -r besothaiku/desktoptheme/besothaiku $out/share/plasma/desktoptheme/besothaiku
      cp -r besothaiku/themes/besothaiku $out/share/aurorae/themes/besothaiku
      cp -r besothaiku/Kvantum/BesotHaiku $out/share/Kvantum/BesotHaiku
      cp besothaiku/BesotHaiku.colors $out/share/color-schemes/BesotHaiku.colors
      cp -r besothaiku/wallpapers/BesotHaiku $out/share/wallpapers/BesotHaiku
      chmod -R u+w $out/share
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/besothaiku"}
      runHook postInstall
    '';
  };

  besotIcons = pkgs.stdenvNoCC.mkDerivation {
    pname = "besot-haiku-icons";
    version = "0-unstable-2026-06-30";
    src = besotSrc;
    nativeBuildInputs = [ pkgs.gtk3 ];
    dontDropIconThemeCache = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons
      cp -r besothaiku/icons/BesotHaiku $out/share/icons/BesotHaiku
      chmod -R u+w $out/share/icons/BesotHaiku
      find $out/share/icons/BesotHaiku -name '* *' -delete
      find $out/share/icons/BesotHaiku -xtype l -delete
      substituteInPlace $out/share/icons/BesotHaiku/index.theme \
        --replace-fail 'Inherits=breeze' 'Inherits=Papirus-Light,breeze,hicolor' \
        --replace-fail '128x128/apps,' '128x128/apps'
      gtk-update-icon-cache -q -t -f $out/share/icons/BesotHaiku
      runHook postInstall
    '';
  };

  besotIconBundle = pkgs.symlinkJoin {
    name = "besot-papirus-icons";
    paths = [
      besotIcons
      pkgs.papirus-icon-theme
    ];
  };

  besotSddm = pkgs.stdenvNoCC.mkDerivation {
    pname = "besot-sddm";
    version = "2.0-unstable-2026-06-30";
    src = besotSrc;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/sddm/themes
      cp -r besothaiku/sddm/themes/besot $out/share/sddm/themes/besot
      chmod -R u+w $out/share/sddm/themes/besot
      rm -f $out/share/sddm/themes/besot/theme.conf.user
      runHook postInstall
    '';
  };

  customSddm = themeLib.mkCustomSddm {
    theme = "besot";
    package = besotSddm;
    testName = "test-sddm-besot";
  };

  besotBase16 = {
    scheme = "Besot Haiku";
    author = "phob1an (Besot)";
    base00 = "d8d8d8";
    base01 = "e8e8e8";
    base02 = "c8d8e8";
    base03 = "737373";
    base04 = "4a4a4a";
    base05 = "1f1f1f";
    base06 = "111111";
    base07 = "ffffff";
    base08 = "c9302c";
    base09 = "e06c1f";
    base0A = "f2c641";
    base0B = "4b9c3e";
    base0C = "3b8a8a";
    base0D = "336699";
    base0E = "7a5299";
    base0F = "8f5e34";
  };
in
{
  polarity = "light";

  base16Scheme = besotBase16;
  wallpaper = "${besotKde}/share/wallpapers/BesotHaiku/contents/images/3840x2160.png";

  cursor = {
    package = pkgs.kdePackages.breeze;
    name = "breeze_cursors";
    size = 24;
  };

  icons = {
    package = besotIconBundle;
    dark = "BesotHaiku";
    light = "BesotHaiku";
  };

  kde = {
    panelLayout = "besot";
    packages = [
      besotKde
      customSddm.testPackage
    ];
    plasmaTheme = "besothaiku";
    colorScheme = "BesotHaiku";
    widgetStyle = "kvantum";
    kvantumTheme = "BesotHaiku";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__besothaiku";
    };
    inherit (customSddm) sddm;
  };
}
