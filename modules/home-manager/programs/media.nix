{ pkgs, ... }:
# media - control and enjoy audio/video
{
  home.packages = with pkgs; [
    # audio control
    audacity
    pavucontrol
    playerctl
    pulsemixer
    # easyeffects
    # jamesdsp

    # images
    imv
    ffmpeg
    upscayl

    # music
    spotify
    tiddl
    # tidal-hifi

    # video
    stremio-linux-shell
  ];

  programs = {
    mpv = {
      enable = true;
    };
  };

  services = {
    playerctld.enable = true;
  };
}
