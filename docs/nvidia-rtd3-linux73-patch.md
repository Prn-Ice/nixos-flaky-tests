# NVIDIA RTD3 Patch Broke the Build on Driver 620.85.02

## Problem

`sudo nixos-rebuild switch --flake .#nixos-gnome-ubuntu` failed while building
`nvidia-open-620.85.02-7.3.8`:

```
applying patch .../c66b7b8abd779011b34ea6285487f0d1f5aa1f5a.patch
patching file kernel-open/nvidia/nv-pci.c
Hunk #1 FAILED at 46.
Hunk #2 FAILED at 481.
2 out of 3 hunks FAILED -- saving rejects to file kernel-open/nvidia/nv-pci.c.rej
```

`hosts/nixos/hardware/nvidia.nix` was adding NVIDIA PR
[#1512](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1512) to the open
kernel modules to fix Runtime D3 on Linux 7.3.

## Root Cause

The patch was written against driver 620.73.04. It modifies
`nv_get_pci_sysfs_config()` / `nv-pci.c`, but driver **620.85.02 no longer has
that function or the sysfs config-file path at all** — NVIDIA reworked the
runtime power code in 620.85.02.

The PR author confirms this in the PR thread (2026-12-02): 620.85.02 fixes
RTD3 on Linux 7.3 in both open and proprietary builds, so the patch is no
longer needed. It was pinned in this repo when nixpkgs still shipped the
older driver, and it was never removed after the flake update to 620.85.02.

## Fix

Drop the patch from `hosts/nixos/hardware/nvidia.nix`:

```nix
driver = config.boot.kernelPackages.nvidiaPackages.latest;

hardware.nvidia = {
  package = driver;
  ...
};
```

The `overrideAttrs` / `passthru.open` wrapper existed only to attach the
patch; with it gone, the package can be used directly.

## Verification

```sh
nix eval --json .#nixosConfigurations.nixos-gnome-ubuntu.config.hardware.nvidia.package.open.patches
# []
```

Then confirm the driver module builds, and after switching check RTD3:

```sh
cat /proc/driver/nvidia/gpus/*/power
# Runtime D3 status: Enabled (fine-grained)
```

## Lesson

When a driver version bump lands in nixpkgs, re-check every `fetchurl` patch
pinned in this repo. Upstream fixes can make a backport both unnecessary and
unappliable.
