# GNOME desktop environment
# https://nixos.wiki/wiki/GNOME
{
  config,
  lib,
  pkgs,
  ...
}:
let
  gnomeTheme = config.my.themeConfig.gnome or { };
  # nixpkgs' gnomeExtensions.paperwm is still on v50.0.1 without GNOME Shell 51 support;
  # pin upstream v51.0.0 directly until nixpkgs catches up.
  paperwm = pkgs.stdenvNoCC.mkDerivation {
    pname = "gnome-shell-extension-paperwm";
    version = "51.0.0";

    src = pkgs.fetchFromGitHub {
      owner = "paperwm";
      repo = "PaperWM";
      rev = "v51.0.0";
      hash = "sha256-m01roFOC/iGHWlKer6X/Qn+MWDl6NJ1YG0KPz3IiqH4=";
    };

    nativeBuildInputs = [ pkgs.glib ];

    buildPhase = ''
      runHook preBuild
      glib-compile-schemas --strict schemas
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      dest=$out/share/gnome-shell/extensions/paperwm@paperwm.github.com
      mkdir -p "$dest"
      cp -r *.js *.ui resources config schemas metadata.json stylesheet.css LICENSE "$dest/"
      runHook postInstall
    '';

    passthru = {
      extensionPortalSlug = "paperwm";
      extensionUuid = "paperwm@paperwm.github.com";
    };
  };

  mkLocalExtension =
    {
      uuid,
      name,
      description,
      code,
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
      extensionJs = pkgs.writeText "${uuid}-extension.js" code;
    in
    pkgs.runCommandLocal "gnome-shell-extension-${lib.strings.sanitizeDerivationName uuid}"
      {
        passthru.extensionUuid = uuid;
      }
      ''
        dest=$out/share/gnome-shell/extensions/${uuid}
        mkdir -p "$dest"
        cp ${metadata} "$dest/metadata.json"
        cp ${extensionJs} "$dest/extension.js"
      '';

  centerPanelClock = mkLocalExtension {
    uuid = "center-panel-clock@local";
    name = "Center Panel Clock";
    description = "Center the top bar clock on the physical monitor instead of offsetting for side docks.";
    code = ''
      import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';
      import * as Main from 'resource:///org/gnome/shell/ui/main.js';

      export default class CenterPanelClockExtension extends Extension {
          enable() {
              this._signals = [];
              const connect = (obj, signal, cb) => {
                  this._signals.push([obj, obj.connect(signal, cb)]);
              };

              this._updateBound = () => this._update();
              connect(Main.panel, 'notify::allocation', this._updateBound);
              connect(Main.panel._leftBox, 'notify::allocation', this._updateBound);
              connect(Main.panel._centerBox, 'notify::allocation', this._updateBound);
              connect(Main.panel._rightBox, 'notify::allocation', this._updateBound);
              connect(global.display, 'workareas-changed', this._updateBound);
              connect(Main.layoutManager, 'monitors-changed', this._updateBound);

              this._update();
          }

          disable() {
              for (const [obj, id] of this._signals)
                  obj.disconnect(id);
              this._signals = [];
              if (Main.panel?._centerBox)
                  Main.panel._centerBox.translation_x = 0;
          }

          _update() {
              const panel = Main.panel;
              const centerBox = panel?._centerBox;
              if (!panel || !centerBox)
                  return;

              const panelBox = panel.get_allocation_box();
              const centerAlloc = centerBox.get_allocation_box();
              const panelWidth = panelBox.x2 - panelBox.x1;
              const centerWidth = centerAlloc.x2 - centerAlloc.x1;
              if (panelWidth <= 0 || centerWidth <= 0)
                  return;

              let desiredX = Math.round((panelWidth - centerWidth) / 2);

              const leftAlloc = panel._leftBox.get_allocation_box();
              const rightAlloc = panel._rightBox.get_allocation_box();
              if (rightAlloc.x2 > rightAlloc.x1) {
                  const minX = leftAlloc.x2;
                  const maxX = rightAlloc.x1 - centerWidth;
                  if (minX <= maxX)
                      desiredX = Math.max(minX, Math.min(desiredX, maxX));
              }

              const nextTx = desiredX - centerAlloc.x1;
              if (centerBox.translation_x !== nextTx)
                  centerBox.translation_x = nextTx;
          }
      }
    '';
  };

  trayDrawer = mkLocalExtension {
    uuid = "tray-drawer@local";
    name = "Tray Drawer";
    description = "Collapse AppIndicator icons behind a 16px Quick Settings chevron toggle and align them vertically.";
    code = ''
      import Clutter from 'gi://Clutter';
      import GLib from 'gi://GLib';
      import St from 'gi://St';

      import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';
      import * as Main from 'resource:///org/gnome/shell/ui/main.js';
      import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';

      export default class TrayDrawerExtension extends Extension {
          enable() {
              this._expanded = false;
              this._syncing = false;
              this._signals = [];
              this._iconSignals = new Set();

              this._button = new PanelMenu.Button(0.5, 'Tray Drawer', true);
              this._button.set_style('-natural-hpadding: 6px; -minimum-hpadding: 4px;');
              this._icon = new St.Icon({
                  icon_name: 'pan-start-symbolic',
                  icon_size: 16,
                  style_class: 'system-status-icon',
                  y_align: Clutter.ActorAlign.CENTER,
              });
              this._icon.set_style('icon-size: 16px; padding: 0;');
              const iconBin = new St.Widget({
                  layout_manager: new Clutter.BinLayout(),
                  y_align: Clutter.ActorAlign.CENTER,
              });
              iconBin.add_child(this._icon);
              this._button.add_child(iconBin);

              this._button.connect('button-release-event', () => {
                  this._toggle();
                  return Clutter.EVENT_STOP;
              });
              this._button.connect('key-press-event', (_actor, event) => {
                  const sym = event.get_key_symbol();
                  if (sym === Clutter.KEY_Return || sym === Clutter.KEY_space || sym === Clutter.KEY_KP_Enter) {
                      this._toggle();
                      return Clutter.EVENT_STOP;
                  }
                  return Clutter.EVENT_PROPAGATE;
              });

              Main.panel.addToStatusArea('tray-drawer', this._button, 0, 'right');

              const scheduleSync = () => {
                  if (!this._syncing)
                      this._sync();
              };
              this._signals.push([Main.panel._rightBox, Main.panel._rightBox.connect('child-added', scheduleSync)]);
              this._signals.push([Main.panel._rightBox, Main.panel._rightBox.connect('child-removed', scheduleSync)]);

              this._sync();
              this._timeoutId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 500, () => {
                  this._timeoutId = 0;
                  this._sync();
                  return GLib.SOURCE_REMOVE;
              });
          }

          disable() {
              if (this._timeoutId) {
                  GLib.source_remove(this._timeoutId);
                  this._timeoutId = 0;
              }
              for (const [obj, id] of this._signals)
                  obj.disconnect(id);
              this._signals = [];
              for (const [icon, sigIds] of this._iconSignals) {
                  for (const id of sigIds)
                      icon.disconnect(id);
                  delete icon._trayDrawerWatched;
              }
              this._iconSignals.clear();

              for (const [id, indicator] of Object.entries(Main.panel.statusArea)) {
                  if (id.startsWith('appindicator-') && indicator?.container)
                      indicator.container.show();
              }

              this._button?.destroy();
              this._button = null;
              this._icon = null;
          }

          _toggle() {
              this._expanded = !this._expanded;
              this._sync();
          }

          _normalizeIcon(icon) {
              icon.y_align = Clutter.ActorAlign.CENTER;
              if ('icon_size' in icon)
                  icon.icon_size = 16;
              if (icon.set_style)
                  icon.set_style('icon-size: 16px; width: 16px; height: 16px; padding: 0;');

              if (!icon._trayDrawerWatched) {
                  icon._trayDrawerWatched = true;
                  const reapply = () => this._normalizeIcon(icon);
                  const sigIds = [
                      icon.connect('notify::gicon', reapply),
                      icon.connect('notify::icon-name', reapply),
                      icon.connect('notify::icon-size', () => {
                          if (icon.icon_size !== 16)
                              icon.icon_size = 16;
                      }),
                  ];
                  const entry = [icon, sigIds];
                  this._iconSignals.add(entry);
                  icon.connect('destroy', () => this._iconSignals.delete(entry));
              }
          }

          _normalizeIconsIn(actor) {
              if (!actor)
                  return;
              if (actor instanceof St.Icon)
                  this._normalizeIcon(actor);
              for (const child of actor.get_children?.() ?? [])
                  this._normalizeIconsIn(child);
          }

          _sync() {
              if (this._syncing || !this._button)
                  return;
              this._syncing = true;
              try {
                  const rightBox = Main.panel._rightBox;
                  let count = 0;
                  for (const [id, indicator] of Object.entries(Main.panel.statusArea)) {
                      const inRightBox = indicator?.container?.get_parent() === rightBox;
                      if (id !== 'quickSettings' && inRightBox) {
                          if (!indicator._trayDrawerStyled && indicator.set_style) {
                              indicator.set_style('-natural-hpadding: 6px; -minimum-hpadding: 4px;');
                              indicator._trayDrawerStyled = true;
                          }
                          if (!id.startsWith('appindicator-'))
                              this._normalizeIconsIn(indicator);
                      }
                      if (!id.startsWith('appindicator-') || !indicator?.container)
                          continue;
                      count++;
                      if (indicator._box) {
                          indicator._box.y_align = Clutter.ActorAlign.CENTER;
                          if (indicator._box.set_style)
                              indicator._box.set_style('spacing: 0; padding: 0;');
                      }
                      if (indicator._icon)
                          this._normalizeIcon(indicator._icon);
                      if (this._expanded)
                          indicator.container.show();
                      else
                          indicator.container.hide();
                  }

                  if (this._button.container.get_parent() === rightBox &&
                      rightBox.get_first_child() !== this._button.container) {
                      rightBox.set_child_below_sibling(this._button.container, null);
                  }

                  this._icon.icon_name = this._expanded ? 'pan-end-symbolic' : 'pan-start-symbolic';
                  this._button.visible = count > 0;
              } finally {
                  this._syncing = false;
              }
          }
      }
    '';
  };

  windowOpacity = mkLocalExtension {
    uuid = "window-opacity@local";
    name = "Window Opacity";
    description = "Apply subtle translucency to Firefox windows while keeping fullscreen and dragged windows opaque.";
    code = ''
      import Meta from 'gi://Meta';
      import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';

      const TARGET_OPACITY = 230;

      export default class WindowOpacityExtension extends Extension {
          enable() {
              this._grabbedWindow = null;
              this._globalSignals = [];
              this._windows = new Map();

              const connectGlobal = (obj, signal, cb) => {
                  this._globalSignals.push([obj, obj.connect(signal, cb)]);
              };

              connectGlobal(global.display, 'window-created', (_display, metaWindow) => {
                  this._trackWindow(metaWindow);
              });
              connectGlobal(global.display, 'grab-op-begin', (_display, metaWindow) => {
                  this._grabbedWindow = metaWindow;
                  this._sync(metaWindow);
              });
              connectGlobal(global.display, 'grab-op-end', (_display, metaWindow) => {
                  if (this._grabbedWindow === metaWindow)
                      this._grabbedWindow = null;
                  this._sync(metaWindow);
              });
              connectGlobal(global.window_manager, 'map', (_wm, actor) => {
                  this._trackWindow(actor?.meta_window, actor);
              });

              for (const actor of global.get_window_actors())
                  this._trackWindow(actor?.meta_window, actor);
          }

          disable() {
              for (const [obj, id] of this._globalSignals)
                  obj.disconnect(id);
              this._globalSignals = [];
              this._grabbedWindow = null;

              for (const metaWindow of Array.from(this._windows.keys()))
                  this._untrackWindow(metaWindow, true);
          }

          _isTarget(metaWindow) {
              if (!metaWindow || metaWindow.window_type !== Meta.WindowType.NORMAL)
                  return false;
              const wmClass = (metaWindow.get_wm_class() || "").toLowerCase();
              return wmClass === 'firefox' || wmClass.startsWith('firefox-');
          }

          _shouldBeTranslucent(metaWindow) {
              return (
                  this._isTarget(metaWindow) &&
                  !metaWindow.fullscreen &&
                  !metaWindow.minimized &&
                  this._grabbedWindow !== metaWindow
              );
          }

          _trackWindow(metaWindow, explicitActor = null) {
              if (!metaWindow)
                  return;

              let entry = this._windows.get(metaWindow);
              if (!entry) {
                  entry = { winSignals: [], actor: null, actorSignals: [] };
                  this._windows.set(metaWindow, entry);

                  const connectWin = (signal, cb) => {
                      entry.winSignals.push(metaWindow.connect(signal, cb));
                  };
                  connectWin('notify::fullscreen', () => this._sync(metaWindow));
                  connectWin('notify::wm-class', () => this._sync(metaWindow));
                  connectWin('notify::minimized', () => this._sync(metaWindow));
                  connectWin('unmanaged', () => this._untrackWindow(metaWindow, false));
              }

              const actor = explicitActor || metaWindow.get_compositor_private();
              if (actor && !actor.is_destroyed?.() && entry.actor !== actor) {
                  if (entry.actor && !entry.actor.is_destroyed?.()) {
                      for (const id of entry.actorSignals)
                          entry.actor.disconnect(id);
                  }
                  entry.actorSignals = [];
                  entry.actor = actor;

                  const connectActor = (signal, cb) => {
                      entry.actorSignals.push(actor.connect(signal, cb));
                  };
                  connectActor('transitions-completed', () => this._sync(metaWindow));
                  connectActor('notify::opacity', () => {
                      if (
                          this._shouldBeTranslucent(metaWindow) &&
                          !actor.get_transition('opacity') &&
                          actor.opacity === 255
                      ) {
                          actor.opacity = TARGET_OPACITY;
                      }
                  });
                  connectActor('destroy', () => {
                      if (entry.actor === actor) {
                          entry.actor = null;
                          entry.actorSignals = [];
                      }
                  });
              }

              this._sync(metaWindow);
          }

          _untrackWindow(metaWindow, restoreOpacity) {
              const entry = this._windows.get(metaWindow);
              if (!entry)
                  return;

              for (const id of entry.winSignals)
                  metaWindow.disconnect(id);

              if (entry.actor && !entry.actor.is_destroyed?.()) {
                  for (const id of entry.actorSignals)
                      entry.actor.disconnect(id);
                  if (restoreOpacity && this._isTarget(metaWindow))
                      entry.actor.opacity = 255;
              }

              this._windows.delete(metaWindow);
          }

          _sync(metaWindow) {
              if (!metaWindow)
                  return;

              const actor = this._windows.get(metaWindow)?.actor ?? metaWindow.get_compositor_private();
              if (!actor || actor.is_destroyed?.())
                  return;

              if (this._shouldBeTranslucent(metaWindow)) {
                  if (!actor.get_transition('opacity') && actor.opacity !== TARGET_OPACITY)
                      actor.opacity = TARGET_OPACITY;
              } else if (this._isTarget(metaWindow)) {
                  if (!metaWindow.minimized && actor.opacity !== 255)
                      actor.opacity = 255;
              }
          }
      }
    '';
  };
in
{
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];
    # there is some weirdness happening here
    # https://github.com/NixOS/nixpkgs/issues/160923
    xdgOpenUsePortal = true;
  };

  services.xserver.enable = true;

  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  security.pam.services.gdm-fingerprint.fprintAuth = false;

  # Match gsd-xsettings's 48px XWayland cursor size (2x for 166% fractional scaling)
  # so XWayland apps (Audacity, Wine/Proton games, etc.) don't shrink to Stylix's 24px env override.
  environment.sessionVariables.XCURSOR_SIZE = "48";
  environment.variables.XCURSOR_SIZE = lib.mkForce "48";

  services.udev.packages = [ pkgs.gnome-settings-daemon ];

  environment.systemPackages =
    (with pkgs; [
      gnome-tweaks
      gnomeExtensions.appindicator
      gnomeExtensions.clipboard-indicator
      gnomeExtensions.compiz-alike-magic-lamp-effect
      gnomeExtensions.compiz-windows-effect
      gnomeExtensions.ddterm
      gnomeExtensions.kando-integration
      gnomeExtensions.nonlinear-animation-is-all-you-need
      gnomeExtensions.user-themes
      centerPanelClock
      trayDrawer
      windowOpacity
      paperwm
      lollypop
      wayland-utils
      wl-clipboard
    ])
    ++ (gnomeTheme.packages or [ ]);

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;

  programs.kdeconnect = {
    enable = true;
    # 1. Ignore playerctld in GSConnect's MPRIS manager to prevent a D-Bus
    #    re-entrancy deadlock when playerctld proxies GSConnect's own player.
    # 2. Tolerate Gio.TlsError.EOF in LAN download() when peers (e.g. KDE Connect
    #    macOS) close the TLS socket without sending a close_notify alert.
    package = pkgs.gnomeExtensions.gsconnect.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        substituteInPlace "$out/share/gnome-shell/extensions/gsconnect@andyholmes.github.io/service/components/mpris.js" \
          --replace-fail "if (!name.includes('GSConnect'))" "if (!name.includes('GSConnect') && name !== 'org.mpris.MediaPlayer2.playerctld')" \
          --replace-fail "if (name.includes('GSConnect'))" "if (name.includes('GSConnect') || name === 'org.mpris.MediaPlayer2.playerctld')"

        substituteInPlace "$out/share/gnome-shell/extensions/gsconnect@andyholmes.github.io/service/backends/lan.js" \
          --replace-fail \
            "const transferredSize = await target.splice_async(
                    connection.input_stream,
                    (Gio.OutputStreamSpliceFlags.CLOSE_SOURCE |
                     Gio.OutputStreamSpliceFlags.CLOSE_TARGET),
                    GLib.PRIORITY_DEFAULT, cancellable);" \
            "let transferredSize;
                try {
                    transferredSize = await target.splice_async(
                        connection.input_stream,
                        Gio.OutputStreamSpliceFlags.NONE,
                        GLib.PRIORITY_DEFAULT, cancellable);
                } catch (e) {
                    if (!e.matches(Gio.TlsError, Gio.TlsError.EOF))
                        throw e;

                    if (typeof target.tell === 'function')
                        transferredSize = target.tell();
                    else if (typeof target.get_data_size === 'function')
                        transferredSize = target.get_data_size();
                    else
                        transferredSize = packet.payloadSize;
                } finally {
                    connection.input_stream.close_async(GLib.PRIORITY_DEFAULT, null, null);
                    try {
                        target.close(null);
                    } catch {}
                }"
      '';
    });
  };
}
