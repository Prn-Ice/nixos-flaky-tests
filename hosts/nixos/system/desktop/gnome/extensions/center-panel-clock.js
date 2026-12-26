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
