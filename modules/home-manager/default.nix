{
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  hasTheme = osConfig.my.theme != null;
  theme = osConfig.my.themeConfig;
  apps = theme.apps or { };
  hasNativeGtk = (theme.gtk or null) != null;
  hasFirefoxAddon = (apps.firefox.addon or null) != null;
  hasBatTheme = (apps.bat.theme or null) != null;
  hasFishTheme = (apps.fish or null) != null;
  sansFont =
    theme.fonts.sansSerif or {
      package = pkgs.noto-fonts;
      name = "Noto Sans";
    };
in
{

  imports = [
    ./programs
    ./shell
  ];

  # Home Manager needs a bit of information about you and the
  # paths it should manage.
  home = {
    username = "prnice";
    homeDirectory = "/home/prnice";

    # This value determines the Home Manager release that your
    # configuration is compatible with. This helps avoid breakage
    # when a new Home Manager release introduces backwards
    # incompatible changes.
    #
    # You can update Home Manager without changing this value. See
    # the Home Manager release notes for a list of state version
    # changes in each release.
    stateVersion = "23.05";
  }
  // lib.optionalAttrs hasNativeGtk {
    pointerCursor.gtk.enable = true;
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  gtk = lib.mkIf hasNativeGtk {
    enable = true;
    theme = theme.gtk;
    gtk4.theme = theme.gtk;
    font = {
      inherit (sansFont) package name;
      size = 10;
    };
  };
}
// lib.optionalAttrs hasTheme {
  # Prefer official packaged app/GTK themes when provided by the active theme; fall back to Stylix otherwise.
  stylix = {
    enableReleaseChecks = false;
    targets = {
      gtk.enable = !hasNativeGtk;
      bat.enable = !hasBatTheme;
      fish.enable = !hasFishTheme;
      firefox = {
        profileNames = [ "default" ];
        colorTheme.enable = !hasFirefoxAddon;
        # Keep web page body text at Firefox's standard 16px (12pt * 4/3)
        # while GTK/app chrome uses 10pt to match KDE Plasma.
        fonts.override.sizes.applications = 12;
      };
      zen-browser.enable = false;
      vscode.enable = false;
    };
  };
}
