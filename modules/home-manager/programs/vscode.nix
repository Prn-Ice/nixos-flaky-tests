{ pkgs, ... }:
{
  programs.vscode = {
    enable = true;
    package = pkgs.vscode-fhs;
    mutableExtensionsDir = true;
    profiles.default.userSettings = builtins.fromJSON (builtins.readFile ./vscode-settings.json);
  };
}
