{
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  vscodeExtensions = osConfig.my.themeConfig.apps.vscode.extensions or [ ];
in
{
  programs.vscode = {
    enable = true;
    package = pkgs.vscode-fhs;
    profiles.default.extensions = lib.mkIf (vscodeExtensions != [ ]) vscodeExtensions;
  };
}
