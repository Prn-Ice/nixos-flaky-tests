{ lib, osConfig, ... }:
let
  hasTheme = osConfig.my.theme != null;
  gnomeTheme = osConfig.my.themeConfig.gnome or { };
  hasNativeShellTheme = (gnomeTheme.shellTheme or null) != null;
in
{
  imports = [
    ../../programs/kando.nix
    ./paperwm.nix
  ];

  dconf.settings = lib.recursiveUpdate (
    {
      "org/gnome/mutter".experimental-features = [
        "scale-monitor-framebuffer"
        "xwayland-native-scaling"
      ];

      "org/gnome/settings-daemon/plugins/power" = {
        idle-dim = true;
        power-saver-profile-on-low-battery = true;
        sleep-inactive-battery-type = "suspend";
        sleep-inactive-battery-timeout = 600;
      };

      "org/gnome/shell".enabled-extensions =
        lib.optional hasTheme "user-theme@gnome-shell-extensions.gcampax.github.com"
        ++ [
          "appindicatorsupport@rgcjonas.gmail.com"
          "auto-refresh-rate@local"
          "center-panel-clock@local"
          "clipboard-indicator@tudmotu.com"
          "compiz-alike-magic-lamp-effect@hermes83.github.com"
          "compiz-windows-effect@hermes83.github.com"
          "ddterm@amezin.github.com"
          "gsconnect@andyholmes.github.io"
          "kando-integration@kando-menu.github.io"
          "nonlinear-animation@nbgroup"
          "paperwm@paperwm.github.com"
          "tray-drawer@local"
          "window-opacity@local"
        ]
        ++ (gnomeTheme.extensions or [ ]);

      "org/gnome/shell/extensions/nonlinear-animation" = {
        # Avoid overshoot curves (e.g. ease-out-back) that drive dash-to-dock actors to negative height and abort GNOME Shell
        mode = "ease-in-out-cubic";
        selected-curve = "preset:ease-in-out-cubic";
        reversal-enabled = false;
        duration-scale = 1.15;
        magic-lamp-duration-ms = 350;
      };

      "org/gnome/shell/extensions/com/github/hermes83/compiz-windows-effect" = {
        resize-effect = false;
      };

      "org/gnome/shell/extensions/clipboard-indicator" = {
        history-size = 30;
        display-mode = 0;
        disable-down-arrow = true;
        enable-keybindings = false;
        move-item-first = true;
        cache-only-favorites = false;
      };

      "org/gnome/shell/extensions/appindicator" = {
        icon-size = 16;
        compact-mode-enabled = true;
      };

      "com/github/amezin/ddterm" = {
        ddterm-toggle-hotkey = [ "F12" ];
        window-position = "top";
        window-size = 0.5;
        panel-icon-type = "none";
      };
    }
    // lib.optionalAttrs (!hasTheme) {
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        accent-color = "blue";
        gtk-theme = "Adwaita";
        icon-theme = "Adwaita";
        cursor-theme = "Adwaita";
      };
      "org/gnome/shell/extensions/user-theme".name = "";
    }
  ) (gnomeTheme.dconf or { });
}
// lib.optionalAttrs hasTheme {
  home.pointerCursor.x11.size = 48;

  stylix.targets = {
    kde.enable = false;
    gnome.enable = !hasNativeShellTheme;
    gtk.enable = lib.mkDefault true;
    # NixOS-level stylix.targets.qt already configures Qt with gnome / adwaita-dark;
    # HM's Qt target only supports qtct and emits a warning when platform is gnome.
    qt.enable = false;
  };
}
