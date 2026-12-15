# Sources:
# https://nixos.wiki/wiki/Nvidia
{
  config,
  pkgs,
  ...
}:
let
  driver = config.boot.kernelPackages.nvidiaPackages.latest;
in
{
  # Do not load nvidia in initrd: with PreserveVideoMemoryAllocations=1,
  # NVIDIA 615.x rejects nv_pmops_freeze (-5) during systemd-hibernate-resume,
  # aborting hibernation restore and falling back to a cold boot.
  # Stage 2 loads nvidia/nvidia_modeset/nvidia_drm automatically.

  # Load NVIDIA driver for Xorg and Wayland
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware = {
    # Enable OpenGL
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        nvidia-vaapi-driver
        libvdpau-va-gl
      ];
      extraPackages32 = with pkgs.pkgsi686Linux; [
        nvidia-vaapi-driver
        libvdpau-va-gl
      ];
    };

    nvidia = {
      package = driver;

      # Enable KMS
      modesetting.enable = true;

      # Power-management (recommended on laptops)
      powerManagement.enable = true;
      powerManagement.finegrained = true;

      # Use the NVidia open source kernel module (not to be confused with the
      # independent third-party "nouveau" open source driver).
      # Support is limited to the Turing and later architectures. Full list of
      # supported GPUs is at:
      # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
      # Only available from driver 515.43.04+
      open = true;

      # Expose nvidia-settings GUI
      nvidiaSettings = true;

      # Default to PRIME offload
      prime = {
        # sync.enable = true;
        offload.enable = true;
        offload.enableOffloadCmd = true;
        amdgpuBusId = "PCI:65:0:0";
        nvidiaBusId = "PCI:1:0:0";
      };
    };

    # Container toolkit (used by Docker, Podman, etc.)
    nvidia-container-toolkit.enable = true;
  };

  # NVIDIA-related userland packages
  environment.systemPackages = with pkgs; [
    nvidia-system-monitor-qt

    # Benchmarks
    glmark2
    # Currently broken
    # unigine-heaven
    phoronix-test-suite
  ];
}
