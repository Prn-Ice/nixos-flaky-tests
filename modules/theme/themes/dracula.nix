{
  inputs,
  pkgs,
  themeLib,
  ...
}:
let
  firefoxAddons =
    (import inputs.stylix.inputs.nur {
      inherit pkgs;
      nurpkgs = pkgs;
    }).repos.rycee.firefox-addons;

  draculaKonsoleColorScheme = {
    Background.Color = "33,34,44";
    BackgroundFaint.Color = "33,34,44";
    BackgroundIntense.Color = "98,114,164";
    Color0.Color = "33,34,44";
    Color0Faint.Color = "33,34,44";
    Color0Intense.Color = "98,114,164";
    Color1.Color = "255,85,85";
    Color1Faint.Color = "255,85,85";
    Color1Intense.Color = "255,110,110";
    Color2.Color = "80,250,123";
    Color2Faint.Color = "80,250,123";
    Color2Intense.Color = "105,255,148";
    Color3.Color = "241,250,140";
    Color3Faint.Color = "241,250,140";
    Color3Intense.Color = "255,255,165";
    Color4.Color = "189,147,249";
    Color4Faint.Color = "189,147,249";
    Color4Intense.Color = "214,172,255";
    Color5.Color = "255,121,198";
    Color5Faint.Color = "255,121,198";
    Color5Intense.Color = "255,146,223";
    Color6.Color = "139,233,253";
    Color6Faint.Color = "139,233,253";
    Color6Intense.Color = "164,255,255";
    Color7.Color = "248,248,242";
    Color7Faint.Color = "248,248,242";
    Color7Intense.Color = "255,255,255";
    Foreground.Color = "248,248,242";
    ForegroundFaint.Color = "248,248,242";
    ForegroundIntense.Color = "255,255,255";
    General = {
      Blur = false;
      ColorRandomization = false;
      Description = "Dracula";
      Opacity = 1;
      Wallpaper = "";
    };
  };

  draculaFishTheme = pkgs.writeText "Dracula Official.theme" ''
    # Dracula Color Palette
    #
    # Foreground: f8f8f2
    # Selection: 44475a
    # Comment: 6272a4
    # Red: ff5555
    # Orange: ffb86c
    # Yellow: f1fa8c
    # Green: 50fa7b
    # Purple: bd93f9
    # Cyan: 8be9fd
    # Pink: ff79c6

    fish_color_normal f8f8f2
    fish_color_command 8be9fd
    fish_color_keyword ff79c6
    fish_color_quote f1fa8c
    fish_color_redirection f8f8f2
    fish_color_end ffb86c
    fish_color_error ff5555
    fish_color_param bd93f9
    fish_color_comment 6272a4
    fish_color_selection --background=44475a
    fish_color_search_match --background=44475a
    fish_color_operator 50fa7b
    fish_color_escape ff79c6
    fish_color_autosuggestion 6272a4
    fish_color_cancel ff5555 --reverse
    fish_color_option ffb86c
    fish_color_history_current --bold
    fish_color_status ff5555
    fish_color_valid_path --underline

    fish_color_cwd 50fa7b
    fish_color_cwd_root red
    fish_color_host bd93f9
    fish_color_host_remote bd93f9
    fish_color_user 8be9fd

    fish_pager_color_progress 6272a4
    fish_pager_color_background
    fish_pager_color_prefix 8be9fd
    fish_pager_color_completion f8f8f2
    fish_pager_color_description 6272a4
    fish_pager_color_selected_background --background=44475a
    fish_pager_color_selected_prefix 8be9fd
    fish_pager_color_selected_completion f8f8f2
    fish_pager_color_selected_description 6272a4
    fish_pager_color_secondary_background
    fish_pager_color_secondary_prefix 8be9fd
    fish_pager_color_secondary_completion f8f8f2
    fish_pager_color_secondary_description 6272a4
  '';

  draculaFishInit = ''
    set -g fish_color_normal f8f8f2
    set -g fish_color_command 8be9fd
    set -g fish_color_keyword ff79c6
    set -g fish_color_quote f1fa8c
    set -g fish_color_redirection f8f8f2
    set -g fish_color_end ffb86c
    set -g fish_color_error ff5555
    set -g fish_color_param bd93f9
    set -g fish_color_comment 6272a4
    set -g fish_color_selection --background=44475a
    set -g fish_color_search_match --background=44475a
    set -g fish_color_operator 50fa7b
    set -g fish_color_escape ff79c6
    set -g fish_color_autosuggestion 6272a4
    set -g fish_color_cancel ff5555 --reverse
    set -g fish_color_option ffb86c
    set -g fish_color_history_current --bold
    set -g fish_color_status ff5555
    set -g fish_color_valid_path --underline
    set -g fish_color_cwd 50fa7b
    set -g fish_color_cwd_root red
    set -g fish_color_host bd93f9
    set -g fish_color_host_remote bd93f9
    set -g fish_color_user 8be9fd
    set -g fish_pager_color_progress 6272a4
    set -g fish_pager_color_background
    set -g fish_pager_color_prefix 8be9fd
    set -g fish_pager_color_completion f8f8f2
    set -g fish_pager_color_description 6272a4
    set -g fish_pager_color_selected_background --background=44475a
    set -g fish_pager_color_selected_prefix 8be9fd
    set -g fish_pager_color_selected_completion f8f8f2
    set -g fish_pager_color_selected_description 6272a4
    set -g fish_pager_color_secondary_background
    set -g fish_pager_color_secondary_prefix 8be9fd
    set -g fish_pager_color_secondary_completion f8f8f2
    set -g fish_pager_color_secondary_description 6272a4
  '';

  auroraeMetadata = pkgs.writeText "dracula-aurorae-metadata.json" (
    themeLib.mkAuroraeMetadata {
      id = "Dracula";
      author = "EliverLara";
      email = "eliverlara@gmail.com";
    }
  );

  plasmaMetadata = pkgs.writeText "dracula-plasma-metadata.json" (
    themeLib.mkPlasmaMetadata {
      id = "Dracula";
      author = "EliverLara";
      email = "eliverlara@gmail.com";
      description = "Dracula theme for Plasma";
    }
  );

  draculaTheme = pkgs.dracula-theme.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
      pkgs.gzip
      pkgs.perl
    ];

    postInstall = (old.postInstall or "") + ''
      chmod -R u+w $out/share
      cp ${auroraeMetadata} $out/share/aurorae/themes/Dracula/metadata.json
      cp ${plasmaMetadata} $out/share/plasma/desktoptheme/Dracula/metadata.json
      rm -rf $out/share/plasma/desktoptheme/Dracula-Solid
      find $out/share/aurorae $out/share/plasma -name metadata.desktop -delete

      # Strip duplicate <style> blocks (e.g. style22 in tooltip.svgz) that override current-color-scheme in KSvg
      ${themeLib.stripNonColorSchemeStylesSvgz "$out/share/plasma/desktoptheme/Dracula"}
      ${themeLib.stripNonColorSchemeStyles "$out/share/plasma/desktoptheme/Dracula"}

      # Use Plasma 6's inset accent-line tabbar.svgz with south/north (and east/west) swapped
      # so the active indicator sits cleanly on the panel edge with zero bleed
      rm -f $out/share/plasma/desktoptheme/Dracula/widgets/tabbar.svgz
      gzip -dc ${pkgs.kdePackages.libplasma}/share/plasma/desktoptheme/default/widgets/tabbar.svgz \
        | sed \
          -e 's/south-active-tab/__TMP_NORTH__/g' \
          -e 's/north-active-tab/south-active-tab/g' \
          -e 's/__TMP_NORTH__/north-active-tab/g' \
          -e 's/east-active-tab/__TMP_WEST__/g' \
          -e 's/west-active-tab/east-active-tab/g' \
          -e 's/__TMP_WEST__/west-active-tab/g' \
        > $out/share/plasma/desktoptheme/Dracula/widgets/tabbar.svg

      # Expose index.theme alongside cursor.theme for GTK/Wayland cursor loaders
      cp $out/share/icons/Dracula-cursors/cursor.theme $out/share/icons/Dracula-cursors/index.theme

      # Keep the bundled 4K Dracula wallpaper, then drop the legacy Qt5 SDDM theme
      mkdir -p $out/share/wallpapers/Dracula
      cp $out/share/sddm/themes/Dracula/assets/background.jpg $out/share/wallpapers/Dracula/dracula.jpg
      rm -rf $out/share/sddm
    '';
  });
in
{
  polarity = "dark";

  base16Scheme = "${pkgs.base16-schemes}/share/themes/dracula.yaml";
  wallpaper = "${draculaTheme}/share/wallpapers/Dracula/dracula.jpg";

  cursor = {
    package = draculaTheme;
    name = "Dracula-cursors";
    size = 24;
  };

  icons = {
    package = pkgs.papirus-icon-theme.override { color = "violet"; };
    dark = "Papirus-Dark";
    light = "Papirus-Light";
  };

  gtk = {
    package = draculaTheme;
    name = "Dracula";
  };

  apps = {
    firefox.addon = firefoxAddons.dracula-dark-colorscheme;
    bat.theme = "Dracula";
    konsole = {
      name = "Dracula";
      colorScheme = draculaKonsoleColorScheme;
    };
    fish = {
      name = "Dracula Official";
      themeFile = draculaFishTheme;
      init = draculaFishInit;
    };
    vscode.extensions = [ pkgs.vscode-extensions.dracula-theme.theme-dracula ];
  };

  kde = {
    panelLayout = "dock";
    packages = [ draculaTheme ];
    plasmaTheme = "Dracula";
    colorScheme = "DraculaPurple";
    widgetStyle = "kvantum-dark";
    kvantumTheme = "Dracula-purple";
    windowDecorations = {
      library = "org.kde.kwin.aurorae";
      theme = "__aurorae__svg__Dracula";
    };
    sddm = themeLib.mkSilentSddm {
      bg = "#282a36";
      surface = "#44475a";
      border = "#6272a4";
      fg = "#f8f8f2";
      accent = "#bd93f9";
      accentFg = "#282a36";
      warningColor = "#f1fa8c";
      errorColor = "#ff5555";
    };
  };
}
