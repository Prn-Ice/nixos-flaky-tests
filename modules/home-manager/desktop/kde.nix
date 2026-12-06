{
  pkgs,
  inputs,
  osConfig,
  ...
}:
let
  theme = osConfig.my.themeConfig;
in
{
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

  home.packages = [
    (pkgs.callPackage ../programs/pkgs/plasmavantage { })
  ];

  # Let plasma-manager and Kvantum own KDE styling while Stylix themes GTK/CLI apps.
  stylix.targets = {
    kde.enable = false;
    gnome.enable = false;
    qt.enable = false;
  };

  xdg.configFile."Kvantum/kvantum.kvconfig".text = ''
    [General]
    theme=${theme.kde.kvantumTheme}
  '';

  programs.plasma = {
    enable = true;
    overrideConfig = false;

    workspace = {
      theme = theme.kde.plasmaTheme;
      colorScheme = theme.kde.colorScheme;
      widgetStyle = theme.kde.widgetStyle;
      windowDecorations = theme.kde.windowDecorations;
      iconTheme = theme.icons.${theme.polarity};
      cursor = {
        inherit (theme.cursor) size;
        theme = theme.cursor.name;
      };
      wallpaper = theme.wallpaper;
    };
  };
}
