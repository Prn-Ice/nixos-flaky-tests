{ pkgs, themeLib, ... }:
let
  ntLegacySrc = pkgs.fetchFromGitHub {
    owner = "huppiflupp";
    repo = "nt-legacy";
    rev = "26e7a87c56f9e808abd9d8da480d62f6e30a48b7";
    sparseCheckout = [
      "nt-legacy/desktoptheme/nt-legacy"
      "nt-legacy/aurorae/NTLegacy"
      "nt-legacy/color-schemes"
      "nt-legacy/wallpapers/ntlegacy"
      "nt-legacy/icons-nt/NTLegacyIcons"
      "nt-legacy/cursors/NTLegacy_cursors"
    ];
    hash = "sha256-gvhaFD8T6M4JwkTmad3z2SHrpQ7wgVk74CR2yAAz7Rg=";
  };

  auroraeMetadata = themeLib.mkAuroraeMetadata {
    id = "NTLegacy";
    name = "NT Legacy";
    author = "huppiflupp";
    description = "Windows NT 4.0 in petrol - angular frames, square buttons";
    license = "GPL-2.0-or-later";
    version = "0.3.1";
  };

  ntLegacyKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "nt-legacy-kde";
    version = "0.3.1-unstable-2026-10-25";
    src = ntLegacySrc;
    nativeBuildInputs = [ pkgs.perl ];
    passAsFile = [ "auroraeMetadata" ];
    inherit auroraeMetadata;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/color-schemes $out/share/wallpapers
      cp -r nt-legacy/desktoptheme/nt-legacy $out/share/plasma/desktoptheme/nt-legacy
      cp -r nt-legacy/aurorae/NTLegacy $out/share/aurorae/themes/NTLegacy
      cp nt-legacy/color-schemes/NTLegacy.colors $out/share/color-schemes/NTLegacy.colors
      cp -r nt-legacy/wallpapers/ntlegacy $out/share/wallpapers/ntlegacy
      chmod -R u+w $out/share
      cp "$auroraeMetadataPath" $out/share/aurorae/themes/NTLegacy/metadata.json
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/nt-legacy"}
      runHook postInstall
    '';
  };

  ntLegacyIconsPkg = pkgs.stdenvNoCC.mkDerivation {
    pname = "nt-legacy-icons";
    version = "0.3.1-unstable-2026-10-25";
    src = ntLegacySrc;
    nativeBuildInputs = [ pkgs.gtk3 ];
    dontDropIconThemeCache = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons
      cp -r nt-legacy/icons-nt/NTLegacyIcons $out/share/icons/NTLegacyIcons
      chmod -R u+w $out/share/icons/NTLegacyIcons
      find $out/share/icons/NTLegacyIcons -name '* *' -delete
      find $out/share/icons/NTLegacyIcons -xtype l -delete
      gtk-update-icon-cache -q -t -f $out/share/icons/NTLegacyIcons
      runHook postInstall
    '';
  };

  ntLegacyIconBundle = pkgs.symlinkJoin {
    name = "nt-legacy-papirus-icons";
    paths = [
      ntLegacyIconsPkg
      pkgs.papirus-icon-theme
    ];
  };

  ntLegacyCursors = pkgs.stdenvNoCC.mkDerivation {
    pname = "nt-legacy-cursors";
    version = "0.3.1-unstable-2026-10-25";
    src = ntLegacySrc;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons
      cp -r nt-legacy/cursors/NTLegacy_cursors $out/share/icons/NTLegacy_cursors
      runHook postInstall
    '';
  };

  ntLegacyBase16 = {
    scheme = "NT Legacy Teal";
    author = "huppiflupp (nt-legacy)";
    base00 = "d4d0c8";
    base01 = "c0c0c0";
    base02 = "a6caf0";
    base03 = "808080";
    base04 = "404040";
    base05 = "000000";
    base06 = "000000";
    base07 = "ffffff";
    base08 = "c00000";
    base09 = "c06000";
    base0A = "808000";
    base0B = "008000";
    base0C = "008080";
    base0D = "000080";
    base0E = "800080";
    base0F = "804000";
  };
in
{
  polarity = "light";

  base16Scheme = ntLegacyBase16;
  wallpaper = "${ntLegacyKde}/share/wallpapers/ntlegacy/contents/images/3840x2160.jpg";

  cursor = {
    package = ntLegacyCursors;
    name = "NTLegacy_cursors";
    size = 24;
  };

  icons = {
    package = ntLegacyIconBundle;
    dark = "NTLegacyIcons";
    light = "NTLegacyIcons";
  };

  kde = {
    panelLayout = "left-dock";
    packages = [ ntLegacyKde ];
    plasmaTheme = "nt-legacy";
    colorScheme = "NTLegacy";
    widgetStyle = "Windows";
    kvantumTheme = null;
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__NTLegacy";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#008080";
      surface = "#d4d0c8";
      fg = "#ffffff";
      accent = "#000080";
      dateColor = "#d4d0c8";
      extraSettings = {
        "LoginScreen.LoginArea.PasswordInput".content-color = "#000000";
        "LoginScreen.LoginArea.LoginButton".border-color = "#ffffff";
        "LoginScreen.MenuArea.Popups" = {
          background-color = "#d4d0c8";
          content-color = "#000000";
          active-option-background-color = "#000080";
          active-option-content-color = "#ffffff";
        };
        "Tooltips" = {
          background-color = "#ffffe1";
          content-color = "#000000";
        };
      };
    };
  };
}
