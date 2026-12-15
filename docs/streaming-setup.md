# Streaming Setup (Sunshine, OBS, Stremio)

Overview of the modernized streaming configuration across KDE Plasma 6 (`nixos-kde`) and GNOME (`nixos-gnome`).

## Sunshine (`hosts/nixos/hardware/sunshine/default.nix`)

Sunshine (`v2026.914.233613`) now runs by default across all targets without requiring the old `nvidia-sunshine` boot specialisation, static `SAMTULT.bin` EDID firmware override, or `detect-connectors.sh` systemd timer.

- **GPU encoding:** `encoder = "nvenc"` is enabled whenever NVIDIA is active; when NVIDIA is unavailable (under the `no-nvidia` specialisation or in BIOS iGPU-only mode), Sunshine `v2026.914.233613` falls back to Vulkan encoding (`hevc_vulkan` / `h264_vulkan` / `av1_vulkan`) on the AMD 780M iGPU.
  - **Mesa 26.3+ RADV Vulkan black-screen fix:** `hosts/nixos/hardware/sunshine/default.nix` patches `pkgs.sunshine` with upstream PR #6156 (`fix(vulkan): preserve imported scanout buffer contents`, fixing LizardByte/Sunshine #6153 / #6170) to acquire imported DMA-BUF scanout buffers from `VK_IMAGE_LAYOUT_GENERAL` instead of `VK_IMAGE_LAYOUT_UNDEFINED` and release them back to `VK_QUEUE_FAMILY_EXTERNAL`. Without this, Mesa 26.3+ RADV zeroes the buffer contents on transition, causing black frames in Moonlight. Drop the override once nixpkgs updates Sunshine past PR #6156.
  - **Portal D-Bus `GMainContext` deadlock & GNOME tray fix:** `hosts/nixos/hardware/sunshine/default.nix` patches `src/platform/linux/portalgrab.cpp` (`portal::dbus_t::connect_to_portal()`) to push and run a dedicated per-call `GMainContext` instead of `g_main_loop_new(nullptr, FALSE)` on GLib's global default context, and sets `system_tray = "disabled"` on GNOME. Previously, Sunshine's Qt6 tray instantiated a `QApplication` (which failed on GNOME without a native tray) whose GLib event dispatcher contended on the default `GMainContext`, causing `portal::dbus_t::connect_to_portal()` to deadlock in `g_main_context_wait_internal()` on Moonlight connect and `sunshine.service` to hit its 10s forced-shutdown `SIGTRAP` on stop.
  - Note: nixpkgs' default `pkgs.sunshine` is binary-cached and uses FFmpeg 9 non-CUDA NVENC on Linux. If zero-copy CUDA color conversion is ever needed, override `services.sunshine.package = pkgs.sunshine.override { cudaSupport = true; cudaPackages = pkgs.cudaPackages; };` (triggers local CUDA builds).
- **Input & controllers:** `services.sunshine` enables `hardware.uinput.enable` (with `prnice` in the `uinput` group in `hosts/nixos/system/users.nix`), and `hosts/nixos/hardware/sunshine/default.nix` adds a `uhid` udev rule for DualShock/DualSense virtual controllers.
- **Web UI CSRF (`v2026`):** Accessing the Sunshine Web UI (`https://localhost:47990`) from another device requires declaring `csrf_allowed_origins` in `services.sunshine.settings`. Sunshine no longer auto-opens the Web UI on startup.

### KDE Plasma 6 (`config.my.desktop == "kde"`)

- Uses native KWin Wayland screencasting (`capture = "kwin"`, `capSysAdmin = false`), targeting `output_name = "Virtual-sunshine"`.
- `sunshine-vdisplay` (`hosts/nixos/hardware/sunshine/sunshine-vdisplay.{nix,sh}`, wrapping `kdePackages.krfb`'s `krfb-virtualmonitor` and `kscreen-doctor`) manages a dynamic virtual display per stream:
  - Reads `SUNSHINE_CLIENT_WIDTH`, `SUNSHINE_CLIENT_HEIGHT`, and `SUNSHINE_CLIENT_FPS` from Moonlight.
  - Spawns `Virtual-sunshine` on connect, reuses matching custom refresh modes (avoiding duplicate entries in `kwinoutputconfig.json`) or adds one via `kscreen-doctor` when FPS != 60, cleanly stops `plasma-kscreen-osd.service` so KScreen's OSD doesn't segfault in `libKF6Screen` (`WaylandOutputDevice::setWlConfig`) and trigger DrKonqi, and tears the virtual display down on disconnect.
  - **Apps exposed to Moonlight:**
    - `Desktop (Extended)` — adds `Virtual-sunshine` alongside the laptop display.
    - `Desktop (Virtual Only)` — disables physical outputs after `Virtual-sunshine` appears and re-enables them before tearing down the virtual display.
    - `Steam Big Picture` — launches Steam Big Picture in virtual-only mode.

### GNOME (`config.my.desktop == "gnome"`)

- Uses XDG Desktop Portal screencasting (`capture = "portal"`, `output_name = "Meta-0"`, via `xdg-desktop-portal-gnome`) with `services.sunshine.autoStart = false`.
- **Why on-demand:** Sunshine `2026.914.233613` hardcodes `SOURCE_TYPE_MONITOR = 1` in `portalgrab.cpp` (never requesting portal-native `VIRTUAL`), while `xdg-desktop-portal-gnome` 51.0 persists virtual monitors by `connector` (`Meta-0`) and aborts restore if `Meta-0` is absent when Sunshine starts.
- **`sunshine-gnome` CLI (`hosts/nixos/hardware/sunshine/sunshine-gnome.{nix,py}`):** Wraps Mutter 51.1's `org.gnome.Mutter.ScreenCast.RecordVirtual` (`is-platform = true` + preset `modes`) and `gdctl`:
  - `sunshine-gnome start [extend|only] [--mode 2960x1848@120] [--scale 2]` — creates/enables `Meta-0` at the requested mode (`extend` places it right of the primary display; `only` disables the laptop display), then starts `sunshine.service`.
  - `sunshine-gnome stop` (and `destroy` alias) — stops `sunshine.service`, terminates the `RecordVirtual` holder and waits for `Meta-0` to disappear **before** restoring the physical layout via `gdctl`.
    - **Why `stop` tears down the holder (Mutter 51.1 crash fix):** Disabling `Meta-0` via `gdctl` while the `RecordVirtual` stream is still active sets the virtual monitor's `crtc_config` to `NULL`, causing Mutter's `monitors-changed` -> `meta_stream_source_renegotiate()` -> `meta_stream_source_virtual_get_specs()` -> `meta_virtual_monitor_get_crtc_mode()` to dereference `crtc_config->mode` (`SIGSEGV`), crashing GNOME Shell back to GDM.
  - `sunshine-gnome status` — reports holder PID, `Meta-0` state, and `sunshine.service` status.
- **Screen share approval:** On GNOME, approve **Virtual remote monitor** in the Share dialog when starting a session. Because Mutter's `meta-stream-source-virtual.c` increments the virtual monitor serial (`0x000001`, `0x000002`, ...) each time a `RecordVirtual` stream is recreated and `xdg-desktop-portal-gnome` matches restore tokens by `vendor:product:serial`, restarting after `sunshine-gnome stop` will prompt once for the new virtual monitor serial (while reconnects within the same running `sunshine-gnome` session reuse the restore token without prompting). If the portal state ever gets stuck, use Sunshine Web UI → **Troubleshooting → Clear Portal Token**.
- **Remote start tip:** You can bind `sunshine-gnome start only` / `sunshine-gnome stop` as GSConnect commands to toggle streaming from your phone/tablet before opening Moonlight.

## OBS Studio & Virtual Camera (`hosts/nixos/hardware/obs_webcam.nix`)

Replaced manual `v4l2loopback` kernel module/modprobe configuration and `wrapOBS` with NixOS's declarative `programs.obs-studio` module (`enableVirtualCamera = true` + `obs-studio-plugins.droidcam-obs`).

## Stremio (`modules/home-manager/programs/media.nix`)

Replaced the disabled custom `stremio-linux-shell` CEF derivation with upstream `pkgs.stremio-linux-shell` (`1.3.0`, GTK4/WebKitGTK 6.0/mpv).
