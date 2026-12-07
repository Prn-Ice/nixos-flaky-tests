{ pkgs, themeLib, ... }:
let
  irixiumSrc = pkgs.fetchFromGitLab {
    domain = "www.opencode.net";
    owner = "phob1an";
    repo = "irixium";
    rev = "1393aca28d2c5fdf8ef6a6cf9c4075969d36e1c3";
    hash = "sha256-RsWtpAUUAuAtbgFa67SUd3ocoz1fnpPnMbz7TzFYdDg=";
  };

  irixiumKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "irixium-kde";
    version = "7.0-unstable-2026-12-03";
    src = irixiumSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/Kvantum $out/share/color-schemes $out/share/wallpapers
      cp -r desktoptheme/irixium $out/share/plasma/desktoptheme/irixium
      cp -r themes/irixium $out/share/aurorae/themes/irixium
      cp -r Kvantum/Irixium $out/share/Kvantum/Irixium
      cp Irixium.colors $out/share/color-schemes/Irixium.colors
      cp -r wallpapers/Irixium $out/share/wallpapers/Irixium
      cp -r wallpapers.new/Irixium $out/share/wallpapers/Irixium-Logo
      chmod -R u+w $out/share
      # Keep native Plasma 6 metadata.json only (drop legacy metadata.desktop duplicates)
      find $out/share/aurorae $out/share/plasma -name metadata.desktop -delete
      # Guard against any non-current-color-scheme <style> overrides in Plasma SVGs
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/irixium"}
      runHook postInstall
    '';
  };

  irixiumIcons = pkgs.stdenvNoCC.mkDerivation {
    pname = "irixium-icons";
    version = "5.0-unstable-2026-12-03";
    src = irixiumSrc;
    nativeBuildInputs = [ pkgs.gtk3 ];
    dontDropIconThemeCache = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons
      cp -r icons/Irixium $out/share/icons/Irixium
      chmod -R u+w $out/share/icons/Irixium
      find $out/share/icons/Irixium -name '* *' -delete
      find $out/share/icons/Irixium -xtype l -delete
      substituteInPlace $out/share/icons/Irixium/index.theme \
        --replace-fail 'Inherits=hicolor,breeze' 'Inherits=Papirus-Light,breeze,hicolor'
      gtk-update-icon-cache -q -t -f $out/share/icons/Irixium
      runHook postInstall
    '';
  };

  papirusBlueGrey = pkgs.papirus-icon-theme.override { color = "bluegrey"; };

  irixiumIconBundle = pkgs.symlinkJoin {
    name = "irixium-papirus-icons";
    paths = [
      irixiumIcons
      papirusBlueGrey
    ];
  };

  irixiumSddm = pkgs.stdenvNoCC.mkDerivation {
    pname = "irixium-sddm";
    version = "5.0-unstable-2026-12-03";
    src = irixiumSrc;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/sddm/themes
      cp -r sddm/themes/Irixium $out/share/sddm/themes/Irixium
      chmod -R u+w $out/share/sddm/themes/Irixium
      rm -f $out/share/sddm/themes/Irixium/theme.conf.user
      if [ ! -f $out/share/sddm/themes/Irixium/assets/sback.svg ] && [ -f $out/share/sddm/themes/Irixium/sback.svg ]; then
        cp $out/share/sddm/themes/Irixium/sback.svg $out/share/sddm/themes/Irixium/assets/sback.svg
      fi
      runHook postInstall
    '';
  };

  customSddm = themeLib.mkCustomSddm {
    theme = "Irixium";
    package = irixiumSddm;
    testName = "test-sddm-irixium";
  };

  irixiumBase16 = {
    scheme = "Irixium";
    author = "Derived from phob1an/irixium (SGI Indigo Magic)";
    base00 = "c1c1c1";
    base01 = "b2b2b2";
    base02 = "9ebfbf";
    base03 = "616161";
    base04 = "3d3333";
    base05 = "111111";
    base06 = "000000";
    base07 = "e4e4e4";
    base08 = "a63a3a";
    base09 = "b55400";
    base0A = "8f6314";
    base0B = "1f7a44";
    base0C = "3b6e6c";
    base0D = "245494";
    base0E = "724480";
    base0F = "8a5232";
  };
in
{
  polarity = "light";

  base16Scheme = irixiumBase16;
  wallpaper = "${irixiumKde}/share/wallpapers/Irixium/contents/images/3840x2160.jpg";

  cursor = {
    package = pkgs.kdePackages.breeze;
    name = "breeze_cursors";
    size = 24;
  };

  icons = {
    package = irixiumIconBundle;
    dark = "Irixium";
    light = "Irixium";
  };

  kde = {
    panelLayout = "irixium";
    packages = [
      irixiumKde
      customSddm.testPackage
    ];
    plasmaTheme = "irixium";
    colorScheme = "Irixium";
    widgetStyle = "kvantum";
    kvantumTheme = "Irixium";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__irixium";
    };
    inherit (customSddm) sddm;
  };
}
