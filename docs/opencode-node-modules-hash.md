# opencode node_modules hash mismatch

## Problem

After updating `flake.lock` on 2026-11-03/04, `nixos-rebuild switch` failed while
building `opencode` 2.2.5:

```text
error: hash mismatch in fixed-output derivation '...-opencode-node_modules-2.2.5.drv':
         specified: sha256-xfOVcw1+waLVNhFDwzOtzxrUSQEogvn88YomydOlhwc=
            got:    sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA=
```

This is an upstream nixpkgs bug, not a local configuration problem
([NixOS/nixpkgs#582673](https://github.com/NixOS/nixpkgs/issues/582673)).

## Root cause

- nixpkgs sets a single `outputHash` for `opencode`'s `node_modules` fixed-output
  derivation, which is produced by `bun install`.
- The 2.2.5 hash was calculated while nixpkgs still used bun 1.4.2.
- bun 1.4.4 changed `bun install` to filter optional dependencies by the host
  libc. The resulting tree is no longer host-independent:
  - x86_64-linux: `sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA=`
  - aarch64-darwin: `sha256-dIveiaiPFGSItwLyeMuPDxTE9gpvvnlTCB/+nG24qCc=`
- The proposed upstream fix (`--libc="*"` to restore a host-independent tree) is
  still under review in
  [NixOS/nixpkgs#582675](https://github.com/NixOS/nixpkgs/pull/582675).

## Solution

`modules/home-manager/programs/development.nix` overrides the `node_modules`
fixed-output derivation with the x86_64-linux hash and passes the patched
`opencode` to `opencode-desktop`, which inherits `node_modules` from it:

```nix
opencode = pkgs.opencode.overrideAttrs (old: {
  node_modules =
    if (old.node_modules.outputHash or null) == "sha256-xfOVcw1+waLVNhFDwzOtzxrUSQEogvn88YomydOlhwc="
    then
      old.node_modules.overrideAttrs (_: {
        outputHash = "sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA=";
      })
    else old.node_modules;
});

opencode-desktop = pkgs.opencode-desktop.override { inherit opencode; };
```

The hash check makes the override a no-op once nixpkgs ships a corrected hash,
including if upstream switches to the `--libc="*"`/`dIve…` approach.

## Verification

```sh
nix build .#nixosConfigurations.nixos.config.system.build.toplevel --no-link
```

builds `opencode` 2.2.5 successfully. Remove the override after the nixpkgs fix
reaches the pinned `flake.lock` revision.
