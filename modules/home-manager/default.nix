{ ... }:

{

  imports = [
    ./programs
    ./shell
  ];

  # Home Manager needs a bit of information about you and the
  # paths it should manage.
  home = {
    username = "prnice";
    homeDirectory = "/home/prnice";

    # This value determines the Home Manager release that your
    # configuration is compatible with. This helps avoid breakage
    # when a new Home Manager release introduces backwards
    # incompatible changes.
    #
    # You can update Home Manager without changing this value. See
    # the Home Manager release notes for a list of state version
    # changes in each release.
    stateVersion = "23.05";
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  # Let Stylix theme browsers, VS Code, and Fish alongside the active theme.
  stylix = {
    enableReleaseChecks = false;
    targets = {
      firefox = {
        profileNames = [ "default" ];
        colorTheme.enable = true;
      };
      zen-browser.profileNames = [ "default" ];
    };
  };
}
