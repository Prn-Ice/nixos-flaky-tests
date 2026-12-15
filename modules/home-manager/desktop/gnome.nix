{ lib, osConfig, ... }:
let
  hasTheme = osConfig.my.theme != null;
  gnomeTheme = osConfig.my.themeConfig.gnome or { };
  hasNativeShellTheme = (gnomeTheme.shellTheme or null) != null;
in
{
  imports = [ ../programs/kando.nix ];

  dconf.settings = lib.recursiveUpdate (
    {
      "org/gnome/mutter".experimental-features = [
        "scale-monitor-framebuffer"
        "xwayland-native-scaling"
      ];

      "org/gnome/shell".enabled-extensions =
        lib.optional hasTheme "user-theme@gnome-shell-extensions.gcampax.github.com"
        ++ [
          "appindicatorsupport@rgcjonas.gmail.com"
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

      "org/gnome/shell/extensions/paperwm" = {
        horizontal-margin = 8;
        vertical-margin = 8;
        vertical-margin-bottom = 8;
        window-gap = 8;
        selection-border-size = 0;

        # Keep the GNOME/Ubuntu top bar stock and uncluttered
        disable-topbar-styling = true;
        show-window-position-bar = false;
        show-workspace-indicator = false;
        show-focus-mode-icon = false;
        show-open-position-icon = false;
        topbar-mouse-scroll-enable = false;

        # Don't hijack touchpad gestures, edge hover previews, or minimap overlays
        gesture-enabled = false;
        edge-preview-enable = false;
        minimap-scale = 0.0;
        minimap-shade-opacity = 0;

        # Let GNOME/Mutter handle real maximize/unmaximize cleanly instead of unmaximizing and snapping
        maximize-within-tiling = false;

        # Keep ddterm and Kando floating above tiled windows
        winprops = [
          (builtins.toJSON {
            wm_class = "/com\\.github\\.amezin\\.ddterm/i";
            scratch_layer = true;
          })
          (builtins.toJSON {
            title = "Kando Menu";
            scratch_layer = true;
          })
        ];
      };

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

      "org/gnome/shell/extensions/paperwm/keybindings" = {
        live-alt-tab = lib.hm.gvariant.mkEmptyArray lib.hm.gvariant.type.string;
        live-alt-tab-backward = lib.hm.gvariant.mkEmptyArray lib.hm.gvariant.type.string;
        # Match Karousel's Super+WASD defaults while keeping PaperWM's Super+Arrows as secondary
        switch-left = [
          "<Super>a"
          "<Super>Left"
          "<Super>KP_Left"
        ];
        switch-right = [
          "<Super>d"
          "<Super>Right"
          "<Super>KP_Right"
        ];
        switch-up = [
          "<Super>w"
          "<Super>Up"
          "<Super>KP_Up"
        ];
        switch-down = [
          "<Super>s"
          "<Super>Down"
          "<Super>KP_Down"
        ];
        switch-first = [
          "<Super>1"
          "<Super>Home"
          "<Super>KP_Home"
        ];
        switch-second = [ "<Super>2" ];
        switch-third = [ "<Super>3" ];
        switch-fourth = [ "<Super>4" ];
        switch-fifth = [ "<Super>5" ];
        switch-sixth = [ "<Super>6" ];
        switch-seventh = [ "<Super>7" ];
        switch-eighth = [ "<Super>8" ];
        switch-ninth = [ "<Super>9" ];
        switch-last = [
          "<Super>End"
          "<Super>KP_End"
        ];

        move-left = [
          "<Super><Shift>a"
          "<Super><Shift>KP_Left"
          "<Super><Ctrl>Left"
          "<Super><Ctrl>KP_Left"
          "<Super><Ctrl>comma"
        ];
        move-right = [
          "<Super><Shift>d"
          "<Super><Shift>KP_Right"
          "<Super><Ctrl>Right"
          "<Super><Ctrl>KP_Right"
          "<Super><Ctrl>period"
        ];
        move-up = [
          "<Super><Shift>w"
          "<Super><Shift>KP_Up"
          "<Super><Ctrl>Up"
          "<Super><Ctrl>KP_Up"
        ];
        move-down = [
          "<Super><Shift>s"
          "<Super><Shift>KP_Down"
          "<Super><Ctrl>Down"
          "<Super><Ctrl>KP_Down"
        ];
        # Rebind defaults that would otherwise collide with Super+Shift+W / Super+Shift+R
        switch-open-window-position = [ "<Super><Alt>w" ];
        cycle-height = [ "<Super><Ctrl>r" ];

        cycle-width = [ "<Super>r" ];
        cycle-width-backwards = [
          "<Super><Shift>r"
          "<Super><Alt>r"
        ];
        resize-w-inc = [
          "<Super>equal"
          "<Super>plus"
          "<Super><Shift>plus"
          "<Super>KP_Add"
          "<Super><Ctrl>equal"
          "<Super><Ctrl>plus"
          "<Super><Ctrl>KP_Add"
        ];
        resize-w-dec = [
          "<Super>minus"
          "<Super>KP_Subtract"
          "<Super><Ctrl>minus"
          "<Super><Ctrl>KP_Subtract"
        ];
        resize-h-inc = [
          "<Super><Alt>equal"
          "<Super><Alt>plus"
          "<Super><Alt>KP_Add"
        ];
        resize-h-dec = [
          "<Super><Alt>minus"
          "<Super><Alt>KP_Subtract"
        ];
        center-horizontally = [
          "<Super><Alt>Return"
          "<Super>c"
        ];
        toggle-scratch = [
          "<Super>space"
          "<Super><Ctrl>Escape"
        ];
        drift-left = [
          "<Super><Alt>a"
          "<Super>bracketleft"
        ];
        drift-right = [
          "<Super><Alt>d"
          "<Super>bracketright"
        ];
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
