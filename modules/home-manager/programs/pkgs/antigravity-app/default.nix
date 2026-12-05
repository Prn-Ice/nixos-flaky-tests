# Google Antigravity desktop app (agent workspace).
#
# nixpkgs packages this as `antigravity-hub` but pins 2.32.1, while upstream is
# already on 2.38.0. Track the latest release here until nixpkgs catches up.
#
# To bump: update `version`, `buildId` and the tarball `hash` (x86_64-linux).
# Build IDs are embedded in the download URLs returned by the upstream
# auto-updater manifest:
# https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/manifest/latest-x64-linux.yml
{
  pkgs,
  ...
}:
pkgs.antigravity-hub.overrideAttrs (old: {
  version = "2.38.0";
  src = pkgs.fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/2.38.0-4725664708952064/linux-x64/Antigravity.tar.gz";
    hash = "sha256-fkq2mx5QdPr0OOxmkWvFoezjQFRH/h04FbIOve5P4Hs=";
  };
  passthru = old.passthru // {
    buildId = "4725664708952064";
  };
})
