{ osConfig, ... }:
{
  imports = [
    ./fish
    ./common.nix
    ./starship.nix
  ];

  # add environment variables
  home.sessionVariables = {
    # set default applications
    EDITOR = "vim";
    BROWSER = "firefox";
    TERMINAL = if osConfig.my.desktop == "gnome" then "kgx" else "konsole";

    # enable scrolling in git diff
    DELTA_PAGER = "less -R";

    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
  };

  home.shellAliases = {
    k = "kubectl";
  };
}
