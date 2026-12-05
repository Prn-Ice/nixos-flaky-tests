# Nix 2.35 upgrade blocked by language-server connections

## Symptom

After updating the flake, `sudo nixos-rebuild switch --verbose` restarted
itself with Nix 2.35.6 (the running system used 2.34.9), then stalled at:

```text
nix-instantiate --find-file nixos-system
```

Running that new `nix-instantiate` binary directly with `--debug` exposed:

```text
waiting for exclusive access to the Nix store...
```

## Confirmed cause

Nix 2.35.6's `LocalStore::upgradeDBSchema` requires the migration
`20260309-drop-redundant-indexreferrer`. The local database's
`SchemaMigrations` table was empty and `IndexReferrer` still existed.
Applying the migration requires an exclusive lock on
`/nix/var/nix/db/big-lock`.

`/proc/locks` showed the new root-owned `nix-instantiate` waiting for a write
lock on that file's inode. Four existing `nix-daemon` workers held read
locks; their client PIDs were long-running `nixd-attrset-eval` processes
under VS Code. Idle language-server connections can therefore block this
upgrade indefinitely.

## Diagnosis and recovery

Inspect locks and clients with:

```sh
sudo lslocks --output PID,COMMAND,TYPE,MODE,PATH,BLOCKER
ps -C nix-daemon,nixd,nixd-attrset-eval -o pid,ppid,etime,args
```

To let the migration proceed, close the editor's Nix language-server
connections (for example, exit VS Code), then retry the rebuild from a
separate terminal. Other store clients may also need to finish before an
exclusive lock becomes available.

A command-scoped workaround is to use the running daemon explicitly:

```sh
sudo env NIX_REMOTE=daemon nixos-rebuild switch --flake .#nixos --verbose
```

The new binary's standalone lookup was verified to return immediately
with `NIX_REMOTE=daemon`. A complete switch with this workaround was not
verified during diagnosis; migration is deferred to when the new daemon
opens the store and still requires the old connections to release locks.

Overriding `NIX_PATH` did not help: the wait happens during store
initialization, before the search-path lookup. Non-root evaluation passed
because it used the existing daemon. The rebuild captures the lookup's
stderr, hiding the useful lock-wait message.

Source: https://github.com/NixOS/nix/blob/2.35.6/src/libstore/local-store.cc
