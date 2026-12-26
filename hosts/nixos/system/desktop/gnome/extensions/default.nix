{ lib, pkgs }:
let
  mkLocalExtension =
    {
      uuid,
      name,
      description,
      script,
    }:
    let
      metadata = pkgs.writeText "${uuid}-metadata.json" (
        builtins.toJSON {
          inherit uuid name description;
          shell-version = [
            "50"
            "51"
          ];
        }
      );
    in
    pkgs.runCommandLocal "gnome-shell-extension-${lib.strings.sanitizeDerivationName uuid}"
      {
        passthru.extensionUuid = uuid;
      }
      ''
        dest=$out/share/gnome-shell/extensions/${uuid}
        mkdir -p "$dest"
        cp ${metadata} "$dest/metadata.json"
        cp ${script} "$dest/extension.js"
      '';
in
[
  (mkLocalExtension {
    uuid = "auto-refresh-rate@local";
    name = "Auto Refresh Rate";
    description = "Switch the built-in display refresh rate automatically between AC and battery power.";
    script = ./auto-refresh-rate.js;
  })
  (mkLocalExtension {
    uuid = "center-panel-clock@local";
    name = "Center Panel Clock";
    description = "Center the top bar clock on the physical monitor instead of offsetting for side docks.";
    script = ./center-panel-clock.js;
  })
  (mkLocalExtension {
    uuid = "tray-drawer@local";
    name = "Tray Drawer";
    description = "Collapse AppIndicator icons behind a 16px Quick Settings chevron toggle and align them vertically.";
    script = ./tray-drawer.js;
  })
  (mkLocalExtension {
    uuid = "window-opacity@local";
    name = "Window Opacity";
    description = "Apply subtle translucency to Firefox windows while keeping fullscreen and dragged windows opaque.";
    script = ./window-opacity.js;
  })
]
