{
  config,
  lib,
  pkgs,
  ...
}:
let
  isKde = config.my.desktop == "kde";
  isNoNvidia = builtins.elem "no-nvidia" config.system.nixos.tags;

  virtualName = "sunshine";
  virtualOutput = "Virtual-${virtualName}";

  sunshineVdisplay = pkgs.writeShellApplication {
    name = "sunshine-vdisplay";
    runtimeInputs = with pkgs; [
      kdePackages.krfb
      kdePackages.libkscreen
      coreutils
      gawk
      gnused
      openssl
      util-linux
    ];
    text = ''
      STATE_DIR="''${XDG_RUNTIME_DIR:-/tmp}"
      PID_FILE="$STATE_DIR/sunshine-vdisplay.pid"
      DISABLED_FILE="$STATE_DIR/sunshine-disabled-outputs"

      list_outputs() {
        kscreen-doctor -o 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g' || true
      }

      stop_vdisplay() {
        if [ -f "$DISABLED_FILE" ]; then
          while IFS= read -r out; do
            if [ -n "$out" ]; then
              kscreen-doctor "output.''${out}.enable" || true
            fi
          done < "$DISABLED_FILE"
          rm -f "$DISABLED_FILE"
        fi

        if [ -f "$PID_FILE" ]; then
          pid="$(cat "$PID_FILE" 2>/dev/null || true)"
          if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
            for _ in $(seq 1 20); do
              if ! kill -0 "$pid" 2>/dev/null; then
                break
              fi
              sleep 0.1
            done
            if kill -0 "$pid" 2>/dev/null; then
              kill -9 "$pid" 2>/dev/null || true
            fi
          fi
          rm -f "$PID_FILE"
        fi
      }

      start_vdisplay() {
        local mode="''${1:-extend}"
        stop_vdisplay

        local width height fps_raw fps pass out_name=""
        width="''${SUNSHINE_CLIENT_WIDTH:-1920}"
        height="''${SUNSHINE_CLIENT_HEIGHT:-1080}"
        fps_raw="''${SUNSHINE_CLIENT_FPS:-60}"
        fps="''${fps_raw%%.*}"

        [[ "$width" =~ ^[0-9]+$ ]] || width=1920
        [[ "$height" =~ ^[0-9]+$ ]] || height=1080
        [[ "$fps" =~ ^[0-9]+$ ]] || fps=60

        pass="$(openssl rand -hex 16)"

        setsid krfb-virtualmonitor \
          --resolution "''${width}x''${height}" \
          --name "${virtualName}" \
          --scale 1 \
          --port 5999 \
          --password "$pass" \
          --desktopfile NONE \
          </dev/null >/dev/null 2>&1 &
        echo "$!" > "$PID_FILE"

        for _ in $(seq 1 25); do
          out_name="$(
            list_outputs | awk '
              /^Output:[[:space:]]+[0-9]+[[:space:]]+/ {
                if ($3 == "${virtualOutput}" || $3 ~ /${virtualName}/) {
                  print $3
                  exit
                }
              }
            '
          )"
          if [ -n "$out_name" ]; then
            break
          fi
          sleep 0.2
        done

        if [ -z "$out_name" ]; then
          return 0
        fi

        if [ "$fps" -ne 60 ]; then
          kscreen-doctor "output.''${out_name}.addCustomMode.''${width}.''${height}.$((fps * 1000)).full" || true
          kscreen-doctor "output.''${out_name}.mode.''${width}x''${height}@''${fps}" || true
        fi

        if [ "$mode" = "only" ]; then
          local enabled_phys
          enabled_phys="$(
            list_outputs | awk -v vout="$out_name" '
              /^Output:[[:space:]]+[0-9]+[[:space:]]+/ {
                if (cur != "" && enabled && cur != vout && cur !~ /^Virtual-/) {
                  print cur
                }
                cur = $3
                enabled = 0
                next
              }
              /^[[:space:]]*enabled([[:space:]]|$)/ {
                enabled = 1
              }
              END {
                if (cur != "" && enabled && cur != vout && cur !~ /^Virtual-/) {
                  print cur
                }
              }
            '
          )"

          if [ -n "$enabled_phys" ]; then
            printf '%s\n' "$enabled_phys" > "$DISABLED_FILE"
            kscreen-doctor "output.''${out_name}.primary" || true
            while IFS= read -r phys; do
              if [ -n "$phys" ]; then
                kscreen-doctor "output.''${phys}.disable" || true
              fi
            done <<< "$enabled_phys"
          fi
        fi
      }

      case "''${1:-}" in
        start)
          start_vdisplay "''${2:-extend}"
          ;;
        stop)
          stop_vdisplay
          ;;
        *)
          echo "Usage: sunshine-vdisplay {start [extend|only]|stop}" >&2
          exit 1
          ;;
      esac
    '';
  };

  sunshineGnomePy = pkgs.writeText "sunshine-gnome.py" ''
    import argparse
    import json
    import os
    import re
    import signal
    import subprocess
    import sys
    import time
    from pathlib import Path

    import gi

    gi.require_version("GLib", "2.0")
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio, GLib

    RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
    PID_FILE = RUNTIME_DIR / "sunshine-gnome-vdisplay.pid"
    LAYOUT_FILE = RUNTIME_DIR / "sunshine-gnome-layout.json"

    SCREENCAST_BUS = "org.gnome.Mutter.ScreenCast"
    SCREENCAST_PATH = "/org/gnome/Mutter/ScreenCast"
    SCREENCAST_IFACE = "org.gnome.Mutter.ScreenCast"
    SCREENCAST_SESSION_IFACE = "org.gnome.Mutter.ScreenCast.Session"

    DISPLAY_BUS = "org.gnome.Mutter.DisplayConfig"
    DISPLAY_PATH = "/org/gnome/Mutter/DisplayConfig"
    DISPLAY_IFACE = "org.gnome.Mutter.DisplayConfig"

    DEFAULT_MODE = "2960x1848@120"
    PRESET_MODES = [
        (2960, 1848, 120.0, 2.0),
        (2960, 1848, 60.0, 2.0),
        (2560, 1600, 120.0, 1.5),
        (2560, 1600, 60.0, 1.5),
        (2560, 1440, 120.0, 1.0),
        (2560, 1440, 60.0, 1.0),
        (1920, 1200, 120.0, 1.0),
        (1920, 1200, 60.0, 1.0),
        (1920, 1080, 120.0, 1.0),
        (1920, 1080, 60.0, 1.0),
        (1280, 800, 90.0, 1.0),
        (1280, 800, 60.0, 1.0),
    ]

    TRANSFORM_NAMES = {
        0: "normal",
        1: "90",
        2: "180",
        3: "270",
        4: "flipped",
        5: "flipped-90",
        6: "flipped-180",
        7: "flipped-270",
    }


    def parse_mode(spec: str) -> tuple[int, int, float]:
        match = re.fullmatch(r"(\d+)x(\d+)(?:@(\d+(?:\.\d+)?))?", spec.strip())
        if not match:
            raise ValueError(f"Invalid mode '{spec}', expected WxH or WxH@FPS")
        width = int(match.group(1))
        height = int(match.group(2))
        fps = float(match.group(3)) if match.group(3) else 60.0
        if width <= 0 or height <= 0 or fps <= 0:
            raise ValueError(f"Mode dimensions and refresh rate must be positive: '{spec}'")
        return width, height, fps


    def default_scale_for(width: int, height: int) -> float:
        for pw, ph, _pfps, pscale in PRESET_MODES:
            if pw == width and ph == height:
                return pscale
        return 1.0


    def read_pid() -> int | None:
        try:
            pid = int(PID_FILE.read_text().strip())
        except (OSError, ValueError):
            return None
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            PID_FILE.unlink(missing_ok=True)
            return None
        except PermissionError:
            return pid
        return pid


    def is_virtual_monitor(monitor: dict) -> bool:
        return monitor["vendor"] == "MetaVendor" or monitor["connector"].startswith("Meta-")


    def get_display_state() -> tuple[list[dict], list[dict]]:
        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        res = bus.call_sync(
            DISPLAY_BUS,
            DISPLAY_PATH,
            DISPLAY_IFACE,
            "GetCurrentState",
            None,
            None,
            Gio.DBusCallFlags.NONE,
            -1,
            None,
        )
        _serial, raw_monitors, raw_logical, _props = res.unpack()

        monitors = []
        for ids, raw_modes, props in raw_monitors:
            connector, vendor, product, mon_serial = ids
            modes = []
            for mode_id, w, h, refresh, pref_scale, _scales, mprops in raw_modes:
                modes.append(
                    {
                        "id": mode_id,
                        "width": int(w),
                        "height": int(h),
                        "refresh": float(refresh),
                        "preferred_scale": float(pref_scale),
                        "is_current": bool(mprops.get("is-current", False)),
                        "is_preferred": bool(mprops.get("is-preferred", False)),
                    }
                )
            monitors.append(
                {
                    "connector": connector,
                    "vendor": vendor,
                    "product": product,
                    "serial": mon_serial,
                    "modes": modes,
                    "is_builtin": bool(props.get("is-builtin", False)),
                    "display_name": props.get("display-name", connector),
                }
            )

        logical_monitors = []
        for x, y, scale, transform, is_primary, mon_ids, _lprops in raw_logical:
            logical_monitors.append(
                {
                    "x": int(x),
                    "y": int(y),
                    "scale": float(scale),
                    "transform": int(transform),
                    "is_primary": bool(is_primary),
                    "connectors": [m[0] for m in mon_ids],
                }
            )

        return monitors, logical_monitors


    def find_virtual_monitor(monitors: list[dict]) -> dict | None:
        for mon in monitors:
            if is_virtual_monitor(mon):
                return mon
        return None


    def pick_mode(monitor: dict, width: int, height: int, fps: float) -> dict | None:
        exact = [
            m
            for m in monitor["modes"]
            if m["width"] == width
            and m["height"] == height
            and abs(m["refresh"] - fps) < 0.6
        ]
        if exact:
            return exact[0]
        same_size = [
            m for m in monitor["modes"] if m["width"] == width and m["height"] == height
        ]
        if same_size:
            return sorted(same_size, key=lambda m: abs(m["refresh"] - fps))[0]
        return None


    def preferred_or_current_mode(monitor: dict) -> dict | None:
        for flag in ("is_current", "is_preferred"):
            for m in monitor["modes"]:
                if m[flag]:
                    return m
        return monitor["modes"][0] if monitor["modes"] else None


    def build_modes_variant(width: int, height: int, fps: float, scale: float) -> GLib.Variant:
        entries = [(width, height, fps, scale)]
        for pw, ph, pfps, pscale in PRESET_MODES:
            if pw == width and ph == height and abs(pfps - fps) < 0.1:
                continue
            entries.append((pw, ph, pfps, pscale))

        mode_dicts = []
        for idx, (mw, mh, mfps, mscale) in enumerate(entries):
            mode_dicts.append(
                {
                    "size": GLib.Variant("(uu)", (mw, mh)),
                    "refresh-rate": GLib.Variant("d", float(mfps)),
                    "is-preferred": GLib.Variant("b", idx == 0),
                    "preferred-scale": GLib.Variant("d", float(mscale)),
                }
            )
        return GLib.Variant("aa{sv}", mode_dicts)


    def cmd_daemon(mode_spec: str, scale: float | None) -> int:
        width, height, fps = parse_mode(mode_spec)
        pref_scale = scale if scale is not None else default_scale_for(width, height)

        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        (session_path,) = bus.call_sync(
            SCREENCAST_BUS,
            SCREENCAST_PATH,
            SCREENCAST_IFACE,
            "CreateSession",
            GLib.Variant("(a{sv})", ({},)),
            GLib.VariantType("(o)"),
            Gio.DBusCallFlags.NONE,
            -1,
            None,
        ).unpack()

        record_props = {
            "is-platform": GLib.Variant("b", True),
            "cursor-mode": GLib.Variant("u", 1),
            "modes": build_modes_variant(width, height, fps, pref_scale),
        }

        bus.call_sync(
            SCREENCAST_BUS,
            session_path,
            SCREENCAST_SESSION_IFACE,
            "RecordVirtual",
            GLib.Variant("(a{sv})", (record_props,)),
            GLib.VariantType("(o)"),
            Gio.DBusCallFlags.NONE,
            -1,
            None,
        )

        bus.call_sync(
            SCREENCAST_BUS,
            session_path,
            SCREENCAST_SESSION_IFACE,
            "Start",
            None,
            None,
            Gio.DBusCallFlags.NONE,
            -1,
            None,
        )

        PID_FILE.write_text(f"{os.getpid()}\n")
        loop = GLib.MainLoop()

        def shutdown(*_args) -> bool:
            try:
                bus.call_sync(
                    SCREENCAST_BUS,
                    session_path,
                    SCREENCAST_SESSION_IFACE,
                    "Stop",
                    None,
                    None,
                    Gio.DBusCallFlags.NONE,
                    -1,
                    None,
                )
            except GLib.Error:
                pass
            PID_FILE.unlink(missing_ok=True)
            loop.quit()
            return False

        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, shutdown)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, shutdown)
        loop.run()
        return 0


    def stop_daemon_pid() -> None:
        pid = read_pid()
        if pid is None:
            PID_FILE.unlink(missing_ok=True)
            return
        try:
            os.kill(pid, signal.SIGTERM)
        except ProcessLookupError:
            PID_FILE.unlink(missing_ok=True)
            return
        for _ in range(20):
            try:
                os.kill(pid, 0)
            except ProcessLookupError:
                PID_FILE.unlink(missing_ok=True)
                return
            time.sleep(0.1)
        try:
            os.kill(pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        PID_FILE.unlink(missing_ok=True)


    def snapshot_physical_layout(monitors: list[dict], logical_monitors: list[dict]) -> list[dict]:
        mon_by_conn = {m["connector"]: m for m in monitors}
        saved = []
        for lm in logical_monitors:
            phys_conns = [
                c
                for c in lm["connectors"]
                if c in mon_by_conn and not is_virtual_monitor(mon_by_conn[c])
            ]
            if not phys_conns:
                continue
            mons = []
            for conn in phys_conns:
                cur = preferred_or_current_mode(mon_by_conn[conn])
                if cur is None:
                    continue
                mons.append({"connector": conn, "mode_id": cur["id"]})
            if mons:
                saved.append(
                    {
                        "x": lm["x"],
                        "y": lm["y"],
                        "scale": lm["scale"],
                        "transform": lm["transform"],
                        "is_primary": lm["is_primary"],
                        "monitors": mons,
                    }
                )
        return saved


    def build_gdctl_args(layout: list[dict]) -> list[str]:
        args = []
        for lm in layout:
            args.extend(
                [
                    "-L",
                    "--x",
                    str(lm["x"]),
                    "--y",
                    str(lm["y"]),
                    "--scale",
                    f"{lm['scale']:g}",
                    "--transform",
                    TRANSFORM_NAMES.get(lm["transform"], "normal"),
                ]
            )
            if lm["is_primary"]:
                args.append("--primary")
            for mon in lm["monitors"]:
                args.extend(["-M", mon["connector"], "--mode", mon["mode_id"]])
        return args


    def run_gdctl(args: list[str]) -> None:
        subprocess.run(["gdctl", "set", *args], check=True)


    def ensure_daemon(mode_spec: str, scale: float | None) -> dict:
        width, height, fps = parse_mode(mode_spec)
        monitors, _logical = get_display_state()
        vmon = find_virtual_monitor(monitors)
        pid = read_pid()

        if vmon is not None and pick_mode(vmon, width, height, fps) is not None and pid is not None:
            return vmon

        if pid is not None and (vmon is None or pick_mode(vmon, width, height, fps) is None):
            stop_daemon_pid()

        if read_pid() is None:
            cmd = [sys.executable, os.path.abspath(__file__), "daemon", "--mode", mode_spec]
            if scale is not None:
                cmd.extend(["--scale", f"{scale:g}"])
            subprocess.Popen(
                cmd,
                start_new_session=True,
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )

        for _ in range(25):
            monitors, _logical = get_display_state()
            vmon = find_virtual_monitor(monitors)
            if vmon is not None and pick_mode(vmon, width, height, fps) is not None:
                return vmon
            time.sleep(0.2)

        raise RuntimeError(
            "Timed out waiting for Mutter virtual monitor (Meta-*) to appear in DisplayConfig"
        )


    def cmd_start(layout_mode: str, mode_spec: str, scale: float | None) -> int:
        width, height, fps = parse_mode(mode_spec)
        vscale = scale if scale is not None else default_scale_for(width, height)

        monitors, logical_monitors = get_display_state()
        if not LAYOUT_FILE.exists():
            saved = snapshot_physical_layout(monitors, logical_monitors)
            if saved:
                LAYOUT_FILE.write_text(json.dumps(saved, indent=2))

        vmon = ensure_daemon(mode_spec, vscale)
        vconn = vmon["connector"]
        chosen_mode = pick_mode(vmon, width, height, fps) or preferred_or_current_mode(vmon)
        if chosen_mode is None:
            raise RuntimeError(f"No usable mode advertised by {vconn}")

        if layout_mode == "only":
            args = [
                "-L",
                "--primary",
                "--scale",
                f"{vscale:g}",
                "-M",
                vconn,
                "--mode",
                chosen_mode["id"],
            ]
        else:
            saved = []
            if LAYOUT_FILE.exists():
                saved = json.loads(LAYOUT_FILE.read_text())
            if not saved:
                saved = snapshot_physical_layout(monitors, logical_monitors)
            if not saved:
                raise RuntimeError("No active physical monitors found for extended layout")

            primary_phys = next(
                (lm["monitors"][0]["connector"] for lm in saved if lm["is_primary"]),
                saved[0]["monitors"][0]["connector"],
            )
            args = build_gdctl_args(saved)
            args.extend(
                [
                    "-L",
                    "--right-of",
                    primary_phys,
                    "--scale",
                    f"{vscale:g}",
                    "-M",
                    vconn,
                    "--mode",
                    chosen_mode["id"],
                ]
            )

        run_gdctl(args)
        subprocess.run(["systemctl", "--user", "start", "sunshine.service"], check=True)

        print(
            f"Sunshine started on {vconn} ({chosen_mode['id']}, scale {vscale:g}, mode={layout_mode})."
        )
        print(
            "First time on GNOME: approve 'Virtual remote monitor' in the Share dialog and enable 'Remember this selection'."
        )
        return 0


    def cmd_stop() -> int:
        subprocess.run(["systemctl", "--user", "stop", "sunshine.service"], check=False)

        monitors, logical_monitors = get_display_state()
        saved = []
        if LAYOUT_FILE.exists():
            try:
                saved = json.loads(LAYOUT_FILE.read_text())
            except (OSError, ValueError):
                saved = []

        if not saved:
            saved = snapshot_physical_layout(monitors, logical_monitors)

        if not saved:
            for mon in monitors:
                if is_virtual_monitor(mon):
                    continue
                pref = preferred_or_current_mode(mon)
                if pref is not None:
                    saved = [
                        {
                            "x": 0,
                            "y": 0,
                            "scale": 1.0,
                            "transform": 0,
                            "is_primary": True,
                            "monitors": [{"connector": mon["connector"], "mode_id": pref["id"]}],
                        }
                    ]
                    break

        if saved:
            run_gdctl(build_gdctl_args(saved))
        LAYOUT_FILE.unlink(missing_ok=True)
        print("Sunshine stopped and physical display layout restored (virtual holder kept warm).")
        return 0


    def cmd_destroy() -> int:
        cmd_stop()
        stop_daemon_pid()
        print("GNOME virtual display holder stopped.")
        return 0


    def cmd_status() -> int:
        pid = read_pid()
        monitors, logical_monitors = get_display_state()
        vmon = find_virtual_monitor(monitors)
        active_conns = {c for lm in logical_monitors for c in lm["connectors"]}
        sunshine_state = subprocess.run(
            ["systemctl", "--user", "is-active", "sunshine.service"],
            capture_output=True,
            text=True,
            check=False,
        ).stdout.strip() or "inactive"

        print(f"Virtual holder: {'running (pid ' + str(pid) + ')' if pid else 'stopped'}")
        if vmon is None:
            print("Virtual monitor: not present")
        else:
            cur = preferred_or_current_mode(vmon)
            enabled = vmon["connector"] in active_conns
            mode_str = cur["id"] if cur else "unknown"
            print(f"Virtual monitor: {vmon['connector']} ({'enabled' if enabled else 'disabled'}, {mode_str})")
        print(f"sunshine.service: {sunshine_state}")
        return 0


    def main() -> int:
        parser = argparse.ArgumentParser(
            prog="sunshine-gnome",
            description="On-demand Mutter RecordVirtual display manager for Sunshine on GNOME Wayland",
        )
        sub = parser.add_subparsers(dest="command", required=True)

        p_start = sub.add_parser("start", help="Enable virtual display and start Sunshine")
        p_start.add_argument(
            "layout",
            nargs="?",
            choices=["extend", "only"],
            default="extend",
            help="Extend desktop onto virtual display or use virtual display only",
        )
        p_start.add_argument("--mode", default=DEFAULT_MODE, help="Virtual mode WxH@FPS")
        p_start.add_argument("--scale", type=float, default=None, help="Logical scale factor")

        sub.add_parser("stop", help="Stop Sunshine and restore physical layout (keeps virtual serial warm)")
        sub.add_parser("destroy", help="Stop Sunshine, restore layout, and terminate virtual display holder")
        sub.add_parser("status", help="Show virtual display and Sunshine status")

        p_daemon = sub.add_parser("daemon", help=argparse.SUPPRESS)
        p_daemon.add_argument("--mode", default=DEFAULT_MODE)
        p_daemon.add_argument("--scale", type=float, default=None)

        args = parser.parse_args()
        if args.command == "start":
            return cmd_start(args.layout, args.mode, args.scale)
        if args.command == "stop":
            return cmd_stop()
        if args.command == "destroy":
            return cmd_destroy()
        if args.command == "status":
            return cmd_status()
        if args.command == "daemon":
            return cmd_daemon(args.mode, args.scale)
        return 1


    if __name__ == "__main__":
        sys.exit(main())
  '';

  sunshineGnome = pkgs.writeShellApplication {
    name = "sunshine-gnome";
    runtimeInputs = [
      (pkgs.python3.withPackages (ps: [ ps.pygobject3 ]))
      pkgs.mutter
      pkgs.systemd
    ];
    text = ''
      export GI_TYPELIB_PATH="${pkgs.glib.out}/lib/girepository-1.0''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
      exec python3 ${sunshineGnomePy} "$@"
    '';
  };
in
{
  # Allow virtual PlayStation/HID controllers (uhid) for Sunshine input emulation.
  # hardware.uinput.enable is already set by services.sunshine.
  services.udev.extraRules = ''
    KERNEL=="uhid", GROUP="input", MODE="0660", OPTIONS+="static_node=uhid", TAG+="uaccess"
  '';

  environment.systemPackages = if isKde then [ sunshineVdisplay ] else [ sunshineGnome ];

  services.sunshine = {
    enable = true;
    autoStart = isKde;
    capSysAdmin = false;
    openFirewall = true;

    settings = {
      capture = if isKde then "kwin" else "portal";
      output_name = if isKde then virtualOutput else "Meta-0";
    }
    // lib.optionalAttrs (!isNoNvidia) {
      encoder = "nvenc";
    };

    applications = {
      env = {
        PATH = "$(PATH):$(HOME)/.local/bin";
      };
      apps =
        if isKde then
          [
            {
              name = "Desktop (Extended)";
              image-path = "desktop.png";
              prep-cmd = [
                {
                  do = "${lib.getExe sunshineVdisplay} start extend";
                  undo = "${lib.getExe sunshineVdisplay} stop";
                }
              ];
            }
            {
              name = "Desktop (Virtual Only)";
              image-path = "desktop.png";
              prep-cmd = [
                {
                  do = "${lib.getExe sunshineVdisplay} start only";
                  undo = "${lib.getExe sunshineVdisplay} stop";
                }
              ];
            }
            {
              name = "Steam Big Picture";
              image-path = "steam.png";
              detached = [ "steam steam://open/bigpicture" ];
              auto-detach = "true";
              wait-all = "true";
              exit-timeout = "5";
              prep-cmd = [
                {
                  do = "${lib.getExe sunshineVdisplay} start only";
                  undo = "${lib.getExe sunshineVdisplay} stop";
                }
              ];
            }
          ]
        else
          [
            {
              name = "Desktop";
              image-path = "desktop.png";
            }
            {
              name = "Steam Big Picture";
              image-path = "steam.png";
              detached = [ "steam steam://open/bigpicture" ];
              auto-detach = "true";
              wait-all = "true";
              exit-timeout = "5";
            }
          ];
    };
  };
}
