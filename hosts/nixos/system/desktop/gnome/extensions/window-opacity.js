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
