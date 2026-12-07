# Legion iGPU-only hibernate investigation

## Problem

Two direct hibernate attempts on 2026-09-02 failed while Lenovo graphics policy
was `hybrid-igpu-only` and the NVIDIA PCI functions were detached. Both attempts
used the kernel's platform hibernation mode. Firmware ACPI `_PTS(4)` called
`DGHP(One)`, powered the NVIDIA root port back on, and caused a wakeup-pending
rollback before the kernel created a hibernation image. NVIDIA then
re-enumerated into the thawed AMD-only Plasma Wayland session, leaving the
display unusable and requiring forced shutdown.

The detailed boot IDs, timing, ACPI methods, and kernel control flow are recorded
in the LenovoLegionLinuxFrontend repository at
`docs/architecture/igpu-only-driver-handoff.md` and in Beads issue
`lllf-j9t.6.1`.

## Shutdown-mode workaround

`hosts/nixos/hardware/hibernate.nix` now configures the single systemd
`HibernateMode` value `shutdown`. Linux shutdown-mode hibernation skips the ACPI
platform pre-snapshot callback, avoiding `_PTS(4)`, writes the image, and uses
the normal shutdown path.

This setting is fail-closed in systemd 261: `systemd-sleep` replaces its parsed
mode list with the configured value, writes that value to `/sys/power/disk`, and
returns without writing `disk` to `/sys/power/state` if mode selection fails.
There is no `platform` fallback when the configured list contains only
`shutdown`.

No lid-switch or ordinary suspend setting was changed. The existing
`HandleLidSwitch=suspend-then-hibernate`, `mem_sleep_default=s2idle`, and
`SuspendState=mem` settings remain as they were.

## Diagnostics

`scripts/legion-hibernate-diagnostics.sh` is installed as
`/etc/systemd/system-sleep/legion-hibernate-diagnostics`. It exits immediately
unless systemd invokes a direct `hibernate` action. For a controlled run it
captures these root-visible states in
`/var/log/legion-hibernate-diagnostics/<timestamp>-<boot-id>`:

- boot ID, uptime, kernel version, selected `/sys/power/disk` mode, and PM debug
  controls;
- authoritative graphics-mode JSON in the initial capture;
- fixed NVIDIA/root-port presence, driver binding, and runtime-power state in
  the frozen captures, without PCI configuration-space probes;
- ACPI wake configuration, kernel wakeup sources, wake IRQ, and suspend failure
  counters;
- processes, systemd jobs and failures, and the relevant kernel/systemd journal.

The `initial-preflight` snapshot is taken before graphical quiescing. The
`pre-hibernate` and `post-hibernate` snapshots run from systemd's sleep-hook
window while `user.slice` is frozen. An `UNSAFE-HIBERNATION-MODE` marker records
any unexpected mode observed after systemd performs its own mode write.

## Controlled test

The guarded runner is
`LenovoLegionLinuxFrontend/tool/test_igpu_only_hibernate_tty.sh`. It must be run
from a Linux virtual console. It refuses to continue unless:

- the effective final systemd configuration is exactly
  `HibernateMode=shutdown`;
- the kernel advertises shutdown mode;
- no external display is connected;
- policy is `hybrid-igpu-only` with detached, settled topology;
- final root client inspection is complete and reports no active dGPU clients.

The runner enables and verifies `pm_debug_messages` and `pm_print_times`, creates
a fresh persistent evidence run, stops graphical and audio clients, explicitly
selects and verifies `[shutdown]`, and then requires the literal confirmation
`HIBERNATE-SHUTDOWN`. Diagnostics are restored after the command returns. The
display manager is restarted only when hibernate returned successfully and the
dGPU remains detached and settled; otherwise it remains stopped for controlled
Hybrid recovery.

## Validation result

The first shutdown-mode attempt in boot `76d2cb91` on 2026-09-02 successfully
created and restored a hibernation image. The pre-hook snapshot confirmed
`[shutdown]`, so the kernel bypassed ACPI platform preparation and `_PTS(4)`.
It preallocated snapshot memory, froze devices, disabled secondary CPUs, passed
the `pm_wakeup_pending()` check, and entered `swsusp_save()`.

Systemd's `/sys/power/state` write returned successfully and the same kernel boot
ID resumed. Wall clock advanced about 93 seconds while kernel monotonic time
advanced 11.212 seconds, leaving roughly 82 seconds in the powered-off state.
The absent image-write/restore messages were PM-debug messages suppressed by the
runner race below, not evidence that image creation was skipped.

NVIDIA reappeared during kernel device restoration, before systemd's post hook
and before `user.slice` thaw. A MediaTek `mt7921e` restore timeout on
`0000:03:00.0` was a separate device-resume error. The remaining iGPU-only defect
is therefore post-resume NVIDIA topology, not failed hibernation.

The first runner also exposed two instrumentation bugs: `systemctl hibernate`
returned as soon as the job was queued, causing PM diagnostics to be restored
too early, and the frozen hook lacked `bash` in `PATH` for the graphics CLI.
The code now requires an initially inactive `systemd-hibernate.service`, observes
a new nonzero service start timestamp, and tracks that invocation until it
finishes; `--wait` does not make the normal logind request synchronous. It also
supplies Bash, skips the graphics CLI while sessions are frozen, and avoids
`lspci`, broad PCI sysfs scans, power-state reads, and PCI link attributes because
the initial capture runtime-resumed the NVIDIA root port and perturbed the
baseline. Graphical recovery additionally requires complete evidence and a
successful, complete root graphics inspection with zero clients and detached,
settled topology. These fixes passed formatting, syntax, ShellCheck, diff checks,
and a full host build but have not been hardware-retested.

The frontend NixOS module now provides
`services.legionControl.reconcileGraphicsAfterHibernate`, defaulting to the
already-enabled boot reconciliation option. Its post hook checks
`SYSTEMD_SLEEP_ACTION=hibernate` and runs before systemd thaws user sessions.
This covers direct hibernate and the final hibernate stage of
suspend-then-hibernate without running after ordinary suspend.

The first deployed hook validation ran in boot
`fafd892b-38b4-4062-98ee-ffe47e352e62` on 2026-09-03. The kernel explicitly
reported `Hibernation image restored successfully`. About 180 ms after
hibernation exit, the original one-shot hook observed partial NVIDIA topology,
incomplete client inspection, blocked reconciliation, and zero reconciliation
attempts. It exited 2 rather than bypassing the client preflight. NVIDIA DRM and
audio completed attached initialization roughly 1.3 seconds later. The guarded
runner kept the display manager stopped, and the restored system remained
running with no failed units. This proved `udevadm settle` did not establish
driver and device-node readiness.

Frontend revision `4248cf8` replaces the one-shot attempt with authoritative
root reconciliation retries every two seconds under one 60-second deadline. It
rejects confirmed clients, malformed or unsupported JSON, and inconsistent
success immediately. It succeeds only with schema version 1, complete client
inspection, no clients, settled reconciliation, and effective topology matching
the expected attached or detached state. Enabling either boot or hibernate
reconciliation now also loads `legion_laptop`.

The user manually powered off after the failed return. New boot `eb9dea5f`
reconciled to detached/settled topology with no failed units. Full evidence is
stored at
`/var/log/legion-hibernate-diagnostics/2026-09-02T12-40-01+01-00-76d2cb91`.
The bounded-retry hook passes focused shell tests, ShellCheck, Nix formatting,
generated no-op dispatch tests, and a full host build. It is active in NixOS
generation 471 with detached/settled topology, an active display manager, no
failed units, and 3.2 GiB free on `/boot`.

Controlled validation in boot `fe05b2d8-bedb-4bf0-97ad-25f9b14d79f8`
successfully powered off and restored the same hibernation image. At monotonic
466.586 the hook first observed partial topology, incomplete client inspection,
blocked reconciliation, and zero attempts. At 493.858 it reported detached,
settled topology with complete inspection, zero clients, and six attempts.
`user.slice` thawed at 493.862, after the authoritative detached result. The
system retained a working internal display and zero failed units. Evidence is at
`/var/log/legion-hibernate-diagnostics/2026-09-03T21-49-22+01-00-fe05b2d8`.

The test runner falsely returned 1 because the completed transient service's
start timestamp disappeared and sudo authentication expired during the
powered-off interval. Manual audio and display-manager startup restored the UI
without a forced shutdown. The runner now uses a pre-request journal cursor,
requires the post-cursor kernel restored-image message plus inactive
`Result=success` service state, allows journal-ingestion grace, and explicitly
renews sudo before reading privileged evidence. The hibernate reconciliation is
validated, but normal return to an existing graphical/audio session without
manual service recovery remains open. Platform-mode hibernation must not be
used.

## Regression (2026-12-05)

An uncommitted edit in `hosts/nixos/hardware/hibernate.nix` changed
`HibernateMode` back to `platform`, causing iGPU-only hibernate on boot `-1`
(2026-12-05 07:53) to fail identically: ACPI S4 `_PTS(4)` re-powered the dGPU,
rolled back hibernation, and attached `nvidia-drm` to the AMD-only session.
Restored `HibernateMode = "shutdown"`.

## End-to-end graphical resume resolution (2026-12-05 to 2026-12-07)

Restoring a live KDE Plasma Wayland desktop session after shutdown-mode
hibernation in `hybrid-igpu-only` mode required resolving five sequential bugs
between firmware/ACPI, kernel PM console handling, and `legion_cli`:

1. **Post-hibernate sleep hook & dual-function wait**
   (`Prn-Ice/LenovoLegionLinux#13` `31a26e3`,
   `Prn-Ice/LenovoLegionLinuxFrontend#124` `4d80dce`):
   - **Problem:** NVIDIA (`0000:01:00.0` GPU and `0000:01:00.1` audio)
     re-enumerated during hibernate restore while `user.slice` was still
     frozen, with no `system-sleep` hook calling `legion_cli graphics-mode apply`,
     and `GraphicsMode._wait_for_idle()` only waited for the GPU function rather
     than both NVIDIA PCI functions.
   - **Fix:** Added `/etc/systemd/system-sleep/legion-graphics` (alongside the
     upstream/Debian `legion-graphics-sleep` hook) so
     `legion_cli graphics-mode apply` disconnects NVIDIA before `user.slice`
     thaws, and updated `_wait_for_idle()` to wait for both functions.

2. **Driver-global `/dev/nvidiactl` false positive**
   (`Prn-Ice/LenovoLegionLinux#14` `8c1d095`):
   - **Problem:** `GraphicsMode._client_nodes()` included the driver-global
     `/dev/nvidiactl` node, causing processes holding only the control device to
     falsely block post-hibernate GPU disconnect.
   - **Fix:** Ignored `/dev/nvidiactl` in `GraphicsMode._client_nodes()`.

3. **`lsof` FUSE mount warning (`fuse.portal`)**
   (`Prn-Ice/LenovoLegionLinux#15` `2682c37`):
   - **Problem:** While `user.slice` is frozen during `system-sleep`, `lsof`
     could not `stat()` FUSE portal mounts such as `/run/user/1000/doc`
     (`fuse.portal`), failing inspection with warnings.
   - **Fix:** Added `GraphicsMode._fuse_mounts()` and passed `-w` plus `-e <mount>`
     for mounted FUSE filesystems to `lsof`.

4. **ACPI `PG00.M239` / `PWOK` power-state desync**
   (`Prn-Ice/LenovoLegionLinux#16` `8d5fac9`):
   - **Problem:** In the BIOS `M1CN48WW` ACPI tables (`DSDT` + `SSDT10`),
     `PEGP._EJ0()` sets `DGST = 0` and `PG00._OFF()` sets `M239 = 0`. Across
     shutdown-mode hibernation, `PG00.M239` remained `0` in restored RAM while
     firmware cold-booted `PWOK = 1` / `DGST = 1`. Because `M239` already read
     `0`, `PG00._OFF()` skipped `SGPC(Zero)` and left `PWOK == 1` even when
     sysfs reported `D3cold`. `DGHP(0)` then only set `DGBS = 1` without emitting
     `Notify(\_SB.PCI0.GPP0.PEGP, 0x03)`, stalling with
     `The firmware request did not disconnect NVIDIA.`.
   - **Fix:** Added `GraphicsMode._resync_power(gpu)` (toggling `power/control`
     from `"on"` to `"auto"` to drive `PG00._ON()` -> `PG00._OFF()` and
     re-synchronize `M239`/`PWOK`) as a one-shot post-failure resync in
     `GraphicsMode._detach()` for non-live (`not live_nodes`) disconnects.

5. **Linux `kernel/power/console.c` VT-switch bug (`tty2` -> `tty1`)**
   (`Prn-Ice/LenovoLegionLinux#17` `f93679a`,
   `Prn-Ice/LenovoLegionLinuxFrontend#131` `61f886d`):
   - **Problem:** Even after NVIDIA cleanly disconnected before thaw, `kwin_wayland`
     woke up with `drmModeListLessees() failed: Permission denied`,
     `Applying output configuration failed: EACCESS`, and
     `There are no outputs - creating placeholder screen`. Before hibernate in
     `hybrid-igpu-only` mode, only `amdgpu` is present (`drm_fbdev_helper` sets
     `skip_vt_switch = true`, registering `pm_vt_switch_required(dev, false)`
     via `fbmem.c`), so `pm_prepare_console()` returned early leaving
     `vt_switch_done = false` and `static int orig_fgconsole = 0` (`tty1`).
     During resume, `pciehp` hot-added `0000:01:00.0` and `nvidia` (`nv-pci.c`)
     called `pm_vt_switch_required(nvl->dev, NV_TRUE)`, flipping `pm_vt_switch()`
     to `true` mid-hibernate. At `pm_restore_console()`,
     `if (!pm_vt_switch() && !vt_switch_done)` (introduced in Linux commit
     `4266e8fa56`) fell through and executed `vt_move_to_console(0, 0)`,
     switching the foreground VT from `tty2` (Plasma Wayland) to empty `tty1`.
     `systemd-logind` then paused session `2` (`drmDropMaster`, `PauseDevice`,
     and cleared `ACTIVE=2` on `seat0`).
   - **Fix:** Updated the `legion-graphics` sleep hook to save
     `/sys/class/tty/tty0/active` to `/run/legion-graphics-pre-sleep-vt` during
     `pre` (for hibernate/hybrid-sleep/suspend-then-hibernate) and
     unconditionally clean up and restore the saved VT during `post` via `chvt`
     (falling back to `busctl ... org.freedesktop.login1.Seat.SwitchTo`) after
     `legion_cli graphics-mode apply`, before `user.slice` thaws.

### Hardware validation (2026-12-07)

Verified on the Lenovo Legion Slim 7 16APH8 (`82Y4`, BIOS `M1CN48WW`, Linux
`7.3.7`, `systemd 262.2`, KDE Plasma / KWin `6.8.3` Wayland) that direct
hibernate in `hybrid-igpu-only` mode cleanly disconnected NVIDIA (`12:10:50.967`
to `12:10:52.245`), restored `tty2` before `user.slice` thawed (`12:10:52.307`),
and resumed the active Plasma Wayland desktop session cleanly (`12:10:53.062`)
with no manual service recovery required.

## Hybrid hibernate shutdown deadlock & dynamic mode selection (2026-12-07)

- **Problem:** When the graphics policy was switched back to `hybrid` (NVIDIA
  dGPU attached) and `hosts/nixos/hardware/hibernate.nix` forced
  `HibernateMode = "shutdown"` globally, direct hibernation wrote the swap
  image (`12259512 kbytes`) and then hung before cutting power. With `shutdown`
  mode, `kernel_power_off()` invokes `device_shutdown()` -> `nv_pci_shutdown()`
  -> `nv_pci_remove_helper()`, hitting `NVIDIA/open-gpu-kernel-modules#1486`
  (deadlock/spin tearing down a GPU already frozen by `nv_pmops_freeze()`).
- **Fix (`Prn-Ice/LenovoLegionLinux#18`, `Prn-Ice/LenovoLegionLinuxFrontend#132`):**
  Moved `shutdown` mode selection out of the global systemd sleep config and into
  the `legion-graphics` `pre` sleep hook, which writes `shutdown` to
  `/sys/power/disk` only when `igpumode == 1`, no NVIDIA PCI GPU
  (`0x10de:0x03*`) is attached, and the action is not `hybrid-sleep`.
  `hosts/nixos/hardware/hibernate.nix` now leaves systemd's default `platform`
  hibernation mode intact when NVIDIA is present (avoiding `#1486`). Both Hybrid
  (`platform` S4) and iGPU-only (`shutdown` S5) hibernate were validated
  end-to-end on 2026-12-07, and the temporary `legion-hibernate-diagnostics`
  sleep hook was removed.
