# Streaming Setup (Sunshine, OBS, Stremio)

Overview of the modernized streaming configuration across KDE Plasma 6 (`nixos-kde`) and GNOME (`nixos-gnome`).

## Sunshine (`hosts/nixos/hardware/sunshine.nix`)

Sunshine (`v2026.914.233613`) now runs by default across all targets without requiring the old `nvidia-sunshine` boot specialisation, static `SAMTULT.bin` EDID firmware override, or `detect-connectors.sh` systemd timer.

- **GPU encoding:** `encoder = "nvenc"` is enabled whenever NVIDIA is active; under the `no-nvidia` specialisation it is omitted so Sunshine falls back to VAAPI on the AMD iGPU.
  - Note: nixpkgs' default `pkgs.sunshine` is binary-cached and uses FFmpeg 9 non-CUDA NVENC on Linux. If zero-copy CUDA color conversion is ever needed, override `services.sunshine.package = pkgs.sunshine.override { cudaSupport = true; cudaPackages = pkgs.cudaPackages; };` (triggers local CUDA builds).
- **Input & controllers:** `services.sunshine` enables `hardware.uinput.enable` (with `prnice` in the `uinput` group in `hosts/nixos/system/users.nix`), and `sunshine.nix` adds a `uhid` udev rule for DualShock/DualSense virtual controllers.
- **Web UI CSRF (`v2026`):** Accessing the Sunshine Web UI (`https://localhost:47990`) from another device requires declaring `csrf_allowed_origins` in `services.sunshine.settings`. Sunshine no longer auto-opens the Web UI on startup.

### KDE Plasma 6 (`config.my.desktop == "kde"`)

- Uses native KWin Wayland screencasting (`capture = "kwin"`, `capSysAdmin = false`), targeting `output_name = "Virtual-sunshine"`.
- `sunshine-vdisplay` (`pkgs.writeShellApplication` wrapping `kdePackages.krfb`'s `krfb-virtualmonitor` and `kscreen-doctor`) manages a dynamic virtual display per stream:
  - Reads `SUNSHINE_CLIENT_WIDTH`, `SUNSHINE_CLIENT_HEIGHT`, and `SUNSHINE_CLIENT_FPS` from Moonlight.
  - Spawns `Virtual-sunshine` on connect, applies custom refresh rates via `kscreen-doctor` when FPS != 60, and tears it down on disconnect.
  - **Apps exposed to Moonlight:**
    - `Desktop (Extended)` — adds `Virtual-sunshine` alongside the laptop display.
    - `Desktop (Virtual Only)` — disables physical outputs after `Virtual-sunshine` appears and re-enables them before tearing down the virtual display.
    - `Steam Big Picture` — launches Steam Big Picture in virtual-only mode.

### GNOME (`config.my.desktop == "gnome"`)

- Uses XDG Desktop Portal screencasting (`capture = "portal"`, `output_name = "Meta-0"`, via `xdg-desktop-portal-gnome`) with `services.sunshine.autoStart = false`.
- **Why on-demand:** Sunshine `2026.914.233613` hardcodes `SOURCE_TYPE_MONITOR = 1` in `portalgrab.cpp` (never requesting portal-native `VIRTUAL`), while `xdg-desktop-portal-gnome` 51.0 persists virtual monitors by `connector` (`Meta-0`) and aborts restore if `Meta-0` is absent when Sunshine starts.
- **`sunshine-gnome` CLI:** Wraps Mutter 51.1's `org.gnome.Mutter.ScreenCast.RecordVirtual` (`is-platform = true` + preset `modes`) and `gdctl`:
  - `sunshine-gnome start [extend|only] [--mode 2960x1848@120] [--scale 2]` — creates/enables `Meta-0` at the requested mode (`extend` places it right of the primary display; `only` disables the laptop display), then starts `sunshine.service`.
  - `sunshine-gnome stop` — stops `sunshine.service` and restores the physical layout via `gdctl`, keeping the `RecordVirtual` holder alive so `Meta-0` stays ready for zero-popup restarts within the same session.
  - `sunshine-gnome destroy` — stops Sunshine, restores layout, and terminates the `RecordVirtual` holder.
  - `sunshine-gnome status` — reports holder PID, `Meta-0` state, and `sunshine.service` status.
- **First-time setup:** On the first stream, GNOME prompts to share your screen—select **Virtual remote monitor** and enable **"Remember this selection"**. As long as `Meta-0` exists when `sunshine.service` starts, the restore token reuses it without prompting. If the portal prompt ever reappears or breaks, use Sunshine Web UI → **Troubleshooting → Clear Portal Token**.
- **Remote start tip:** You can bind `sunshine-gnome start only` / `sunshine-gnome stop` as GSConnect commands to toggle streaming from your phone/tablet before opening Moonlight.

## OBS Studio & Virtual Camera (`hosts/nixos/hardware/obs_webcam.nix`)

Replaced manual `v4l2loopback` kernel module/modprobe configuration and `wrapOBS` with NixOS's declarative `programs.obs-studio` module (`enableVirtualCamera = true` + `obs-studio-plugins.droidcam-obs`).

## Stremio (`modules/home-manager/programs/media.nix`)

Replaced the disabled custom `stremio-linux-shell` CEF derivation with upstream `pkgs.stremio-linux-shell` (`1.3.0`, GTK4/WebKitGTK 6.0/mpv).
