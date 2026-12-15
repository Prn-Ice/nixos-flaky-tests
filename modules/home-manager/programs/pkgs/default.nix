# Custom packages specific to my home-manager configuration
{ pkgs, ... }:
let
  waves = pkgs.callPackage ./waves { };
  # plasmavantage moved to modules/home-manager/desktop/kde.nix
in
{
  home.packages = [
    waves
  ];
}
