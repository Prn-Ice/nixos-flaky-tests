# Custom packages specific to my home-manager configuration
{ pkgs, ... }:
let
  windsurf = pkgs.callPackage ./windsurf { };
  tidal-dl-ng = pkgs.callPackage ./tidal-dl-ng {
    inherit (pkgs) fetchFromGitHub lib system;
  };
  # plasmavantage moved to modules/home-manager/desktop/kde.nix
  # stremio-linux-shell = pkgs.callPackage ./stremio-linux-shell { };
in
{
  home.packages = [
    # Will remove soon, leaving for reference
    # windsurf
    # tidal-dl-ng
    # stremio-linux-shell # Disabled: CEF CDN (cef-builds.spotifycdn.com) unreachable
  ];
}
