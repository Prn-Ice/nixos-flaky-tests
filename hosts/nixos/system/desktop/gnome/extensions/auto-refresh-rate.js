import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';

const UPOWER_XML = `
<node>
  <interface name="org.freedesktop.UPower">
    <property name="OnBattery" type="b" access="read"/>
  </interface>
</node>`;

const DISPLAY_CONFIG_XML = `
<node>
  <interface name="org.gnome.Mutter.DisplayConfig">
    <method name="GetCurrentState">
      <arg name="serial" direction="out" type="u"/>
      <arg name="monitors" direction="out" type="a((ssss)a(siiddada{sv})a{sv})"/>
      <arg name="logical_monitors" direction="out" type="a(iiduba(ssss)a{sv})"/>
      <arg name="properties" direction="out" type="a{sv}"/>
    </method>
    <method name="ApplyMonitorsConfig">
      <arg name="serial" direction="in" type="u"/>
      <arg name="method" direction="in" type="u"/>
      <arg name="logical_monitors" direction="in" type="a(iiduba(ssa{sv}))"/>
      <arg name="properties" direction="in" type="a{sv}"/>
    </method>
  </interface>
</node>`;

const UPowerProxy = Gio.DBusProxy.makeProxyWrapper(UPOWER_XML);
const DisplayConfigProxy = Gio.DBusProxy.makeProxyWrapper(DISPLAY_CONFIG_XML);

function unpack(props, key) {
    const val = props?.[key];
    if (val == null)
        return null;
    return typeof val.deepUnpack === 'function' ? val.deepUnpack() : val;
}

export default class AutoRefreshRateExtension extends Extension {
    enable() {
        this._enabled = true;
        this._upowerReady = false;
        this._displayReady = false;

        this._upower = new UPowerProxy(
            Gio.DBus.system,
            'org.freedesktop.UPower',
            '/org/freedesktop/UPower',
            (_proxy, error) => {
                if (!this._enabled)
                    return;
                if (error) {
                    console.error('auto-refresh-rate: UPower proxy error:', error);
                    return;
                }
                this._upowerReady = true;
                this._sync();
            }
        );

        this._display = new DisplayConfigProxy(
            Gio.DBus.session,
            'org.gnome.Mutter.DisplayConfig',
            '/org/gnome/Mutter/DisplayConfig',
            (_proxy, error) => {
                if (!this._enabled)
                    return;
                if (error) {
                    console.error('auto-refresh-rate: DisplayConfig proxy error:', error);
                    return;
                }
                this._displayReady = true;
                this._sync();
            }
        );

        this._upowerSignalId = this._upower.connect('g-properties-changed', (_proxy, changed) => {
            if (changed.lookup_value('OnBattery', null) !== null)
                this._sync();
        });
    }

    disable() {
        this._enabled = false;
        if (this._upower && this._upowerSignalId) {
            this._upower.disconnect(this._upowerSignalId);
            this._upowerSignalId = 0;
        }
        this._upower = null;
        this._display = null;
    }

    _sync() {
        if (!this._enabled || !this._upowerReady || !this._displayReady)
            return;

        const onBattery = this._upower.OnBattery;
        if (typeof onBattery !== 'boolean')
            return;

        this._display.GetCurrentStateRemote((result, error) => {
            if (!this._enabled)
                return;
            if (error) {
                console.error('auto-refresh-rate: GetCurrentState failed:', error);
                return;
            }

            const [serial, monitors, logicalMonitors, stateProps] = result;

            const currentModeByConnector = new Map();
            let builtinMonitor = null;

            for (const monitor of monitors) {
                const [[connector], modes, monitorProps] = monitor;
                const current = modes.find(m => unpack(m[6], 'is-current') === true);
                if (current)
                    currentModeByConnector.set(connector, current);

                if (!builtinMonitor && (unpack(monitorProps, 'is-builtin') === true || connector.startsWith('eDP-')))
                    builtinMonitor = monitor;
            }

            if (!builtinMonitor)
                return;

            const [[builtinConnector], builtinModes] = builtinMonitor;
            const currentMode = currentModeByConnector.get(builtinConnector);
            if (!currentMode)
                return;

            const [curModeId, curW, curH, , , , curProps] = currentMode;
            const curRrMode = unpack(curProps, 'refresh-rate-mode') ?? 'fixed';

            // Preserve current resolution and VRR mode when switching refresh rate.
            const sameRes = builtinModes.filter(([, w, h]) => w === curW && h === curH);
            const sameRrMode = sameRes.filter(m => (unpack(m[6], 'refresh-rate-mode') ?? 'fixed') === curRrMode);
            const candidates = sameRrMode.length > 0 ? sameRrMode : sameRes;
            if (candidates.length === 0)
                return;

            // Lowest rate >= 55 Hz on battery (e.g. 60 Hz); highest rate on AC (e.g. 165 Hz).
            const batteryCandidates = candidates.filter(([, , , rate]) => rate >= 55);
            const pool = onBattery && batteryCandidates.length > 0 ? batteryCandidates : candidates;
            const targetMode = pool.reduce((best, mode) =>
                onBattery ? (mode[3] < best[3] ? mode : best) : (mode[3] > best[3] ? mode : best)
            );

            if (targetMode[0] === curModeId)
                return;

            const newLogicalMonitors = logicalMonitors.map(([x, y, scale, transform, primary, lmMonitors]) => [
                x,
                y,
                scale,
                transform,
                primary,
                lmMonitors.map(([connector]) => {
                    const modeId = connector === builtinConnector
                        ? targetMode[0]
                        : (currentModeByConnector.get(connector)?.[0] ?? '');
                    return [connector, modeId, {}];
                }),
            ]);

            const applyProps = {};
            const layoutMode = unpack(stateProps, 'layout-mode');
            if (typeof layoutMode === 'number')
                applyProps['layout-mode'] = GLib.Variant.new_uint32(layoutMode);

            // method = 1: temporary runtime override (does not overwrite monitors.xml).
            this._display.ApplyMonitorsConfigRemote(serial, 1, newLogicalMonitors, applyProps, (_res, applyErr) => {
                if (applyErr)
                    console.error(`auto-refresh-rate: failed to apply ${targetMode[0]}:`, applyErr);
            });
        });
    }
}
