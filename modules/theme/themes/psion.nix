{ pkgs, themeLib, ... }:
let
  psionSrc = pkgs.fetchFromGitLab {
    domain = "www.opencode.net";
    owner = "phob1an";
    repo = "psion";
    rev = "d2730ebe469971f7de99a3513f8ee3ac8026a24b";
    hash = "sha256-eUXDV/P/ZCrDMUf8e5O/ITWKwfBCu2nkHtDtVJnTvDk=";
  };

  psionKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "psion-kde";
    version = "8.1-unstable-2026-12-06";
    src = psionSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/color-schemes $out/share/wallpapers
      cp -r desktoptheme/psion $out/share/plasma/desktoptheme/psion
      cp -r themes/psion $out/share/aurorae/themes/psion
      cp Psion.colors $out/share/color-schemes/Psion.colors
      cp -r wallpapers/SteamCity $out/share/wallpapers/SteamCity
      chmod -R u+w $out/share
      # Keep native Plasma 6 metadata.json only (drop legacy metadata.desktop duplicates)
      find $out/share/aurorae $out/share/plasma -name metadata.desktop -delete
      # Guard against any non-current-color-scheme <style> overrides in Plasma SVGs
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/psion"}
      # Match Qogir/Dracula 4px vertical panel margins so Fuzzy Clock scales properly, and
      # suppress top/top-corner shadows so the flush left dock doesn't shadow the top bar.
      perl -0777 -i -pe '
        s{(<rect\b[^>]*\bid="hint-(?:top|bottom)-margin"[^>]*\bheight=")[^"]+(")}{''${1}4''${2}}gs;
        s{(<rect\b[^>]*\bheight=")[^"]+("[^>]*\bid="hint-(?:top|bottom)-margin")}{''${1}4''${2}}gs;
        s{xlink:href="#shadow-top"}{xlink:href="#shadow-edge-src"}g;
        s{id="shadow-top"}{id="shadow-edge-src"}g;
        s{<use\b[^>]*\bid="shadow-topleft"[^>]*/\s*>\s*}{}gs;
        s{xlink:href="#shadow-topright"}{xlink:href="#shadow-corner-src"}g;
        s{id="shadow-topright"}{id="shadow-corner-src"}g;
        s{(<rect\b[^>]*\bheight=")[^"]+("[^>]*\bid="shadow-hint-top-margin")}{''${1}1''${2}}gs;
        s{(<rect\b[^>]*\bid="shadow-hint-top-margin"[^>]*\bheight=")[^"]+(")}{''${1}1''${2}}gs;
        s{</svg>}{  <rect id="shadow-top" x="84" y="11" width="32" height="1" style="fill:none;opacity:0" />\n  <rect id="shadow-topleft" x="72" y="11" width="12" height="1" style="fill:none;opacity:0" />\n  <rect id="shadow-topright" x="116" y="11" width="12" height="1" style="fill:none;opacity:0" />\n</svg>}s;
      ' $out/share/plasma/desktoptheme/psion/widgets/panel-background.svg
      runHook postInstall
    '';
  };

  buufIcons = pkgs.stdenvNoCC.mkDerivation {
    pname = "buuf-icons-for-plasma";
    version = "23-unstable-2024-11-06";

    src = pkgs.fetchFromGitLab {
      domain = "www.opencode.net";
      owner = "phob1an";
      repo = "buuf-icons-for-plasma";
      rev = "9bd0a9e2f50d0abc3089751ef60e3a1a6f5c6b35";
      sparseCheckout = [
        "16x16"
        "22x22"
        "32x32"
        "48x48"
        "64x64"
        "128x128"
        "index.theme"
      ];
      hash = "sha256-Vyj/f4TnIcU4YfdlFmSHG2QFkWo2GZghrI7+h7t9KQA=";
    };

    nativeBuildInputs = [ pkgs.gtk3 ];
    dontDropIconThemeCache = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons/Buuf-Plasma
      cp -r 16x16 22x22 32x32 48x48 64x64 128x128 index.theme $out/share/icons/Buuf-Plasma/
      chmod -R u+w $out/share/icons/Buuf-Plasma
      find $out/share/icons/Buuf-Plasma -name '* *' -delete
      find $out/share/icons/Buuf-Plasma -xtype l -delete
      substituteInPlace $out/share/icons/Buuf-Plasma/index.theme \
        --replace-fail 'Inherits=breeze-dark' 'Inherits=Papirus-Dark,breeze-dark,hicolor' \
        --replace-fail ',scalable/actions,scalable/actions/small/16x16,scalable/actions/small/22x22' ""
      gtk-update-icon-cache -q -t -f $out/share/icons/Buuf-Plasma
      runHook postInstall
    '';
  };

  papirusPaleBrown = pkgs.papirus-icon-theme.override { color = "palebrown"; };

  psionIcons = pkgs.symlinkJoin {
    name = "psion-buuf-papirus-icons";
    paths = [
      buufIcons
      papirusPaleBrown
    ];
  };

  clockworkTapeSddm = pkgs.stdenvNoCC.mkDerivation {
    pname = "qylock-clockwork-tape-sddm";
    version = "0-unstable-2026";

    src = pkgs.fetchFromGitHub {
      owner = "Darkkal44";
      repo = "qylock";
      rev = "4bf1400a0383695fb6d3e12b28c35f996a3db9a4";
      sparseCheckout = [ "themes/clockwork/tape" ];
      hash = "sha256-Jo+Wwqj53Ktw7AfdmFvHoteOXkYI96ZKzGdC2I7Vk0w=";
    };

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/sddm/themes
      cp -r themes/clockwork/tape $out/share/sddm/themes/clockwork-tape
      runHook postInstall
    '';
  };

  # qylock's themes/clockwork/tape mechanical clock greeter
  customSddm = themeLib.mkCustomSddm {
    theme = "clockwork-tape";
    package = clockworkTapeSddm;
    testName = "test-sddm-clockwork";
    extraPackages = [ pkgs.kdePackages.qtmultimedia ];
  };
in
{
  polarity = "dark";

  base16Scheme = "${pkgs.base16-schemes}/share/themes/gruvbox-dark-medium.yaml";
  wallpaper = "${../wallpapers/psion-fujiden.jpg}";

  cursor = {
    package = pkgs.kdePackages.breeze;
    name = "breeze_cursors";
    size = 24;
  };

  icons = {
    package = psionIcons;
    dark = "Buuf-Plasma";
    light = "Buuf-Plasma";
  };

  kde = {
    panelLayout = "left-dock";
    packages = [
      psionKde
      customSddm.testPackage
    ];
    plasmaTheme = "psion";
    colorScheme = "Psion";
    widgetStyle = "Breeze";
    kvantumTheme = null;
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__psion";
    };
    inherit (customSddm) sddm;
  };
}
