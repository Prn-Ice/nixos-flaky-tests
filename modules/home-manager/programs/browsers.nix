{ lib, osConfig, ... }:
let
  hasTheme = osConfig.my.theme != null;
  firefoxAddon = osConfig.my.themeConfig.apps.firefox.addon or null;
in
{
  programs = {
    google-chrome = {
      enable = true;
    };

    firefox = {
      enable = true;
      # Legacy path pinned to silence warning (home.stateVersion < 26.05).
      # To migrate: move ~/.mozilla/firefox to $XDG_CONFIG_HOME/mozilla/firefox,
      # then change this to "${config.xdg.configHome}/mozilla/firefox".
      # Note: native messaging hosts are not moved automatically.
      configPath = ".mozilla/firefox";
      profiles.default = {
        id = 0;
        name = "default";
        path = "i81chj1u.default";
        isDefault = true;
        extensions =
          if firefoxAddon != null then
            {
              packages = [ firefoxAddon ];
            }
          else if hasTheme then
            {
              # Required by Home Manager so Stylix can write Firefox Color's storage.js
              # without clobbering settings of other extensions.
              settings."FirefoxColor@mozilla.com".force = true;
            }
          else
            { };
        settings = lib.mkIf (firefoxAddon != null) {
          "extensions.activeThemeID" = firefoxAddon.addonId;
          "extensions.autoDisableScopes" = 0;
        };
      };
    };

    zen-browser = {
      enable = true;
    };
  };
}
