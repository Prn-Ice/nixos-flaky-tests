{ pkgs, themeLib, ... }:
let
  nothingSrc = pkgs.fetchFromGitLab {
    owner = "jomada";
    repo = "nothing";
    rev = "4b5056ef213a875a17a79dec0d687762f5460d96";
    hash = "sha256-DfVj08uMgNLxOr5gOt7fZBspezMPiVJm3H8bSNyW0Kg=";
  };

  plasmaMetadata = themeLib.mkPlasmaMetadata {
    id = "Nothing";
    author = "jomada";
    email = "gicalucejo@gmail.com";
    description = "Nothing for Plasma";
    license = "LGPL-2.1-or-later";
    version = "1.4";
  };

  nothingKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "nothing-kde";
    version = "1.4-unstable-2025-03-29";
    src = nothingSrc;
    nativeBuildInputs = [
      pkgs.gzip
      pkgs.perl
    ];
    passAsFile = [ "plasmaMetadata" ];
    inherit plasmaMetadata;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/color-schemes $out/share/wallpapers
      cp -r Nothing $out/share/plasma/desktoptheme/Nothing
      cp -r aurorae/Nothing $out/share/aurorae/themes/Nothing
      cp color-schemes/Nothing.colors $out/share/color-schemes/Nothing.colors
      cp -r wallpapers/Nothing1 wallpapers/Nothing2 wallpapers/Nothing3 $out/share/wallpapers/
      chmod -R u+w $out/share
      cp "$plasmaMetadataPath" $out/share/plasma/desktoptheme/Nothing/metadata.json
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStylesSvgz "$out/share/plasma/desktoptheme/Nothing"}
      runHook postInstall
    '';
  };

  nothingBase16 = {
    scheme = "Nothing";
    author = "jomada (Nothing)";
    base00 = "121212";
    base01 = "1c1c1c";
    base02 = "2a2a2a";
    base03 = "666666";
    base04 = "a0a0a0";
    base05 = "e8e8e8";
    base06 = "f5f5f5";
    base07 = "ffffff";
    base08 = "d71921";
    base09 = "e05246";
    base0A = "d9a05b";
    base0B = "7ec699";
    base0C = "70b8c9";
    base0D = "d71921";
    base0E = "b084cc";
    base0F = "8c2d32";
  };
in
{
  polarity = "dark";

  base16Scheme = nothingBase16;
  wallpaper = "${nothingKde}/share/wallpapers/Nothing1/contents/images/5521x2487.png";

  cursor = {
    package = pkgs.kdePackages.breeze;
    name = "breeze_cursors";
    size = 24;
  };

  icons = {
    package = pkgs.tela-icon-theme;
    dark = "Tela-red-dark";
    light = "Tela-red-light";
  };

  kde = {
    panelLayout = "nothing";
    packages = [ nothingKde ];
    plasmaTheme = "Nothing";
    colorScheme = "Nothing";
    widgetStyle = "Breeze";
    kvantumTheme = null;
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__Nothing";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#121212";
      surface = "#1c1c1c";
      fg = "#e8e8e8";
      accent = "#d71921";
      dateColor = "#d71921";
    };
  };
}
