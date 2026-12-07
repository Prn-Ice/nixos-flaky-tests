{ pkgs, themeLib, ... }:
let
  exposeSrc = pkgs.fetchFromGitLab {
    domain = "www.opencode.net";
    owner = "phob1an";
    repo = "expose";
    rev = "6d2d2954f7cfe1cbc72133646f93618155e91fb8";
    hash = "sha256-F/RbUppviv93KAG/ap63A7gEbjFTfTKaioeZWdHUHVU=";
  };

  exposeAirSrc = pkgs.fetchFromGitLab {
    domain = "www.opencode.net";
    owner = "phob1an";
    repo = "expose-air";
    rev = "5f4a656ef7d0902bed0bf5b9a26c7f2d14303a17";
    hash = "sha256-Md90p3S0rEvTZuYp+y2T16Gft6t+U1d7N0rx9LyUVlo=";
  };

  exposeKde = pkgs.stdenvNoCC.mkDerivation {
    pname = "expose-kde";
    version = "3.0-unstable-2026-11-26";
    src = exposeSrc;
    nativeBuildInputs = [ pkgs.perl ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/plasma/desktoptheme $out/share/aurorae/themes $out/share/Kvantum $out/share/color-schemes $out/share/wallpapers
      cp -r desktoptheme/expose $out/share/plasma/desktoptheme/expose
      cp -r themes/expose $out/share/aurorae/themes/expose
      cp -r Kvantum/Expose $out/share/Kvantum/Expose
      cp Expose.colors $out/share/color-schemes/Expose.colors
      cp -r wallpapers/Bl*ff $out/share/wallpapers/Bloff
      cp -r wallpapers/expose $out/share/wallpapers/expose
      chmod -R u+w $out/share
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/expose"}
      runHook postInstall
    '';
  };

  exposeIcons = pkgs.stdenvNoCC.mkDerivation {
    pname = "expose-air-icons";
    version = "0-unstable-2026";
    src = exposeAirSrc;
    nativeBuildInputs = [ pkgs.gtk3 ];
    dontDropIconThemeCache = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons
      cp -r icons/ExposeAir $out/share/icons/ExposeAir
      chmod -R u+w $out/share/icons/ExposeAir
      find $out/share/icons/ExposeAir -name '* *' -delete
      find $out/share/icons/ExposeAir -xtype l -delete
      substituteInPlace $out/share/icons/ExposeAir/index.theme \
        --replace-fail 'Inherits=breeze,hicolor' 'Inherits=Papirus-Light,breeze,hicolor'
      gtk-update-icon-cache -q -t -f $out/share/icons/ExposeAir
      runHook postInstall
    '';
  };

  exposeIconBundle = pkgs.symlinkJoin {
    name = "expose-papirus-icons";
    paths = [
      exposeIcons
      pkgs.papirus-icon-theme
    ];
  };

  exposeSddm = pkgs.stdenvNoCC.mkDerivation {
    pname = "expose-sddm";
    version = "2.8-unstable-2026-11-26";
    src = exposeSrc;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/sddm/themes
      cp -r sddm/themes/expose $out/share/sddm/themes/expose
      chmod -R u+w $out/share/sddm/themes/expose
      rm -f $out/share/sddm/themes/expose/theme.conf.user
      runHook postInstall
    '';
  };

  customSddm = themeLib.mkCustomSddm {
    theme = "expose";
    package = exposeSddm;
    testName = "test-sddm-expose";
  };

  exposeBase16 = {
    scheme = "Expose";
    author = "phob1an (Expose)";
    base00 = "ece9d8";
    base01 = "e2dfd0";
    base02 = "c1d2ee";
    base03 = "808080";
    base04 = "4a4a4a";
    base05 = "1a1a1a";
    base06 = "000000";
    base07 = "ffffff";
    base08 = "cc3333";
    base09 = "e0661f";
    base0A = "c29611";
    base0B = "3a9d23";
    base0C = "2b8a8a";
    base0D = "245edb";
    base0E = "7b4fa3";
    base0F = "8f5e34";
  };
in
{
  polarity = "light";

  base16Scheme = exposeBase16;
  wallpaper = "${exposeKde}/share/wallpapers/Bloff/contents/images/3840x2160.png";

  cursor = {
    package = pkgs.kdePackages.breeze;
    name = "breeze_cursors";
    size = 24;
  };

  icons = {
    package = exposeIconBundle;
    dark = "ExposeAir";
    light = "ExposeAir";
  };

  kde = {
    panelLayout = "expose";
    desktopWidgets = [
      {
        name = "org.kde.plasma.analogclock";
        position = {
          horizontal = 1220;
          vertical = 110;
        };
        size = {
          width = 180;
          height = 180;
        };
        config.General.showSecondHand = true;
      }
      {
        name = "org.kde.plasma.calculator";
        position = {
          horizontal = 1220;
          vertical = 320;
        };
        size = {
          width = 180;
          height = 270;
        };
      }
    ];
    packages = [
      exposeKde
      customSddm.testPackage
    ];
    plasmaTheme = "expose";
    colorScheme = "Expose";
    widgetStyle = "kvantum";
    kvantumTheme = "Expose";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__expose";
    };
    inherit (customSddm) sddm;
  };
}
