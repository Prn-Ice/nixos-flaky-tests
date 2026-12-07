{ pkgs, themeLib, ... }:
let
  auroraeDarkMetadata = themeLib.mkAuroraeMetadata {
    id = "Qogir-dark";
  };

  qogirKde = pkgs.qogir-kde.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.perl ];
    passAsFile = (old.passAsFile or [ ]) ++ [ "auroraeDarkMetadata" ];
    inherit auroraeDarkMetadata;

    postInstall = (old.postInstall or "") + ''
      chmod -R u+w $out/share
      cp "$auroraeDarkMetadataPath" $out/share/aurorae/themes/Qogir-dark/metadata.json
      find $out/share/aurorae $out/share/plasma $out/share/wallpapers -name metadata.desktop -delete
      # Strip duplicate <style> blocks with hardcoded light colors that override current-color-scheme in KSvg
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme"}
      # Use Plasma 6's inset accent-line tabbar.svgz with south/north (and east/west) swapped
      # so the blue bar sits on the screen edge (bottom of a bottom panel) like Qogir's task bar
      gzip -dc ${pkgs.kdePackages.libplasma}/share/plasma/desktoptheme/default/widgets/tabbar.svgz \
        | sed \
          -e 's/south-active-tab/__TMP_NORTH__/g' \
          -e 's/north-active-tab/south-active-tab/g' \
          -e 's/__TMP_NORTH__/north-active-tab/g' \
          -e 's/east-active-tab/__TMP_WEST__/g' \
          -e 's/west-active-tab/east-active-tab/g' \
          -e 's/__TMP_WEST__/west-active-tab/g' \
        > $out/share/plasma/desktoptheme/Qogir-dark/widgets/tabbar.svg
      rm -f $out/share/plasma/desktoptheme/Qogir-dark/solid/widgets/tabbar.svg
      rm -rf $out/share/sddm
    '';
  });

  qogirIcons =
    (pkgs.qogir-icon-theme.override { themeVariants = [ "default" ]; }).overrideAttrs
      (old: {
        postInstall = (old.postInstall or "") + ''
          chmod -R u+w $out/share/icons/Qogir-Dark
          # Qogir-Dark symlinks symbolic/ to the light theme (#5d656b); copy and recolor for dark panels
          rm -f $out/share/icons/Qogir-Dark/symbolic
          cp -rL $out/share/icons/Qogir/symbolic $out/share/icons/Qogir-Dark/symbolic
          chmod -R u+w $out/share/icons/Qogir-Dark/symbolic
          find $out/share/icons/Qogir-Dark/symbolic -type f -name '*.svg' -exec \
            sed -i 's/#5d656b/#d3dae3/g' {} +
          substituteInPlace $out/share/icons/Qogir-Dark/index.theme \
            --replace-fail 'Inherits=hicolor,breeze' 'Inherits=breeze-dark,hicolor'
          rm -f $out/share/icons/Qogir-Dark/icon-theme.cache
          gtk-update-icon-cache -q -t -f $out/share/icons/Qogir-Dark
        '';
      });

  wallpaper = "${qogirKde}/share/wallpapers/Qogir-dark/contents/images/1920x1080.jpg";
in
{
  inherit wallpaper;

  polarity = "dark";

  # Derived from vinceliuice/Qogir-kde color-schemes/QogirDark.colors
  base16Scheme = {
    base00 = "282a33";
    base01 = "32343d";
    base02 = "42444f";
    base03 = "666a73";
    base04 = "a0a5b1";
    base05 = "e0e5eb";
    base06 = "eceff4";
    base07 = "ffffff";
    base08 = "da4453";
    base09 = "f67400";
    base0A = "fdbc4b";
    base0B = "27ae60";
    base0C = "3daee9";
    base0D = "5294e2";
    base0E = "9b59b6";
    base0F = "2980b9";
  };

  cursor = {
    package = qogirIcons;
    name = "Qogir-Dark";
    size = 24;
  };

  icons = {
    package = qogirIcons;
    dark = "Qogir-Dark";
    light = "Qogir";
  };

  kde = {
    packages = [ qogirKde ];
    plasmaTheme = "Qogir-dark";
    colorScheme = "QogirDark";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "Qogir-dark";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__Qogir-dark";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#282a33";
      surface = "#32343d";
      border = "#42444f";
      fg = "#e0e5eb";
      accent = "#5294e2";
    };
  };
}
