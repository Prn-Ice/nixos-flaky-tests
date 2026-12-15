# GSConnect D-Bus Deadlock with `playerctld`

## Problem

GSConnect became completely unresponsive on D-Bus shortly after starting and connecting to a paired phone (`Galaxy S23`):

- Opening GSConnect Preferences failed with:
  `org.gnome.Shell.Extensions.GSConnect.Preferences.desktop: error sending ActivateAction message to application: Timeout was reached`
- Any D-Bus call to `org.gnome.Shell.Extensions.GSConnect` (such as `org.gtk.Actions.List` or `org.gtk.Application.Busy`) timed out after 25 seconds.
- Incoming TCP data on port 1716 piled up unread in `Recv-Q`.

## Root Cause

A D-Bus re-entrancy deadlock between GSConnect and `playerctld`:

1. When a paired phone reports media playback (e.g., YouTube), GSConnect exports an MPRIS player on the session bus: `org.mpris.MediaPlayer2.GSConnect.<DevicePlayer>`.
2. `playerctld` (enabled via `services.playerctld.enable = true` in `modules/home-manager/programs/media.nix`) tracks active MPRIS players and proxies `org.mpris.MediaPlayer2.playerctld` to that GSConnect-hosted player.
3. GSConnect's MPRIS manager (`service/components/mpris.js`) filters out `GSConnect` names, but **does not** filter out `org.mpris.MediaPlayer2.playerctld`.
4. When GSConnect queries `Position` on `playerctld` using a synchronous D-Bus call (`this._player.call_sync(...)` in `service/components/mpris.js`), `playerctld` forwards the `Properties.Get` call back to `org.mpris.MediaPlayer2.GSConnect.<DevicePlayer>` (GSConnect itself).
5. Because GSConnect's main loop is blocked inside `call_sync()`, it cannot reply to `playerctld`, causing both processes to block until the 25-second D-Bus timeout expires.

## Solution

Patched `pkgs.gnomeExtensions.gsconnect` via `overrideAttrs` in `hosts/nixos/system/desktop/gnome.nix` (`programs.kdeconnect.package`) to ignore `org.mpris.MediaPlayer2.playerctld` in `service/components/mpris.js` (both during initial `ListNames` discovery and in `_onNameOwnerChanged`).

This keeps `playerctld` working for `playerctl` shortcuts (e.g. in Kando) while preventing GSConnect from proxying `playerctld` back to itself.
