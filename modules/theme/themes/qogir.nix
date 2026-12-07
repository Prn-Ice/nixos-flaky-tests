{ pkgs, ... }:
let
  auroraeDarkMetadata = builtins.toJSON {
    KPackageStructure = "aurorae";
    KPlugin = {
      Authors = [
        {
          Email = "vinceliuice@hotmail.com";
          Name = "Vince Liuice";
        }
      ];
      Category = "Plasma 6 Window Decorations";
      Description = "Qogir dark window decorations";
      EnabledByDefault = true;
      Id = "Qogir-dark";
      License = "GPL-3.0-only";
      Name = "Qogir-dark";
      ServiceTypes = [ "aurorae" ];
      Version = "1.0";
    };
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
      find $out/share/plasma/desktoptheme -name '*.svg' -exec \
        perl -0777 -i -pe 's#<style\b(?![^>]*id="current-color-scheme")[^>]*(?:/>|>.*?</style>)##gs' {} +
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
    sddm = {
      preset = "default";
      settings = {
        "LockScreen.Clock".color = "#e0e5eb";
        "LockScreen.Date".color = "#e0e5eb";
        "LockScreen.Message".color = "#e0e5eb";
        "LoginScreen.LoginArea.Avatar" = {
          active-border-size = 2;
          active-border-color = "#5294e2";
          inactive-border-color = "#42444f";
        };
        "LoginScreen.LoginArea.Username".color = "#e0e5eb";
        "LoginScreen.LoginArea.PasswordInput" = {
          content-color = "#e0e5eb";
          background-color = "#32343d";
          background-opacity = 0.85;
          border-size = 1;
          border-color = "#5294e2";
        };
        "LoginScreen.LoginArea.LoginButton" = {
          background-color = "#32343d";
          background-opacity = 0.85;
          active-background-color = "#5294e2";
          active-background-opacity = 1.0;
          content-color = "#e0e5eb";
          active-content-color = "#ffffff";
        };
        "LoginScreen.LoginArea.Spinner".color = "#5294e2";
        "LoginScreen.LoginArea.WarningMessage" = {
          normal-color = "#e0e5eb";
          warning-color = "#fdbc4b";
          error-color = "#da4453";
        };
        "LoginScreen.MenuArea.Popups" = {
          background-color = "#282a33";
          background-opacity = 0.92;
          active-option-background-color = "#42444f";
          active-option-background-opacity = 1.0;
          content-color = "#e0e5eb";
          active-content-color = "#5294e2";
          border-size = 1;
          border-color = "#42444f";
        };
        "LoginScreen.MenuArea.Session" = {
          background-color = "#5294e2";
          active-background-opacity = 0.9;
          content-color = "#e0e5eb";
          active-content-color = "#ffffff";
        };
        "LoginScreen.MenuArea.Layout" = {
          background-color = "#5294e2";
          active-background-opacity = 0.9;
          content-color = "#e0e5eb";
          active-content-color = "#ffffff";
        };
        "LoginScreen.MenuArea.Keyboard" = {
          background-color = "#5294e2";
          active-background-opacity = 0.9;
          content-color = "#e0e5eb";
          active-content-color = "#ffffff";
        };
        "LoginScreen.MenuArea.Power" = {
          background-color = "#5294e2";
          active-background-opacity = 0.9;
          content-color = "#e0e5eb";
          active-content-color = "#ffffff";
        };
        "LoginScreen.VirtualKeyboard" = {
          background-color = "#282a33";
          background-opacity = 0.9;
          key-color = "#32343d";
          key-opacity = 0.95;
          key-content-color = "#e0e5eb";
          key-active-background-color = "#42444f";
          key-active-opacity = 1.0;
          selection-background-color = "#5294e2";
          selection-content-color = "#ffffff";
          primary-color = "#5294e2";
        };
        "Tooltips" = {
          content-color = "#e0e5eb";
          background-color = "#282a33";
          background-opacity = 0.92;
        };
      };
    };
  };
}
