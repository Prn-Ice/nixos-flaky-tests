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
