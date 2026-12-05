# Sources:
# https://nixos.wiki/wiki/Nvidia
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Detect whether we are in the no-nvidia specialisation
  isNoNvidia = builtins.elem "no-nvidia" config.system.nixos.tags;
  usePrimeOffload = config.hardware.nvidia.prime.offload.enable;
  driver = config.boot.kernelPackages.nvidiaPackages.latest;
  # NVIDIA PR 1512 restores the runtime power check on Linux 7.3.
  runtimePowerPatch = pkgs.fetchurl {
    url = "https://github.com/NVIDIA/open-gpu-kernel-modules/commit/c66b7b8abd779011b34ea6285487f0d1f5aa1f5a.patch";
    hash = "sha256-e0I3bz1KkixxKSMdFz71wP+Kkkq+OxIbuQjddGTwzos=";
  };

  # Common NVIDIA configuration
  nvidiaConfig = {
    # Do not load nvidia in initrd: with PreserveVideoMemoryAllocations=1,
    # NVIDIA 615.x rejects nv_pmops_freeze (-5) during systemd-hibernate-resume,
    # aborting hibernation restore and falling back to a cold boot.
    # Stage 2 loads nvidia/nvidia_modeset/nvidia_drm automatically.

    # May help, remove if something is off
    boot.extraModulePackages = [ config.boot.kernelPackages.nvidia_x11 ];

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
        package =
          if usePrimeOffload then
            driver.overrideAttrs (previous: {
              passthru = previous.passthru // {
                open = driver.open.overrideAttrs (module: { patches = module.patches ++ [ runtimePowerPatch ]; });
              };
            })
          else
            driver;

        # Enable KMS
        modesetting.enable = true;

        # Power-management (recommended on laptops)
        powerManagement.enable = true;
        powerManagement.finegrained = usePrimeOffload;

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
  };

  # Configuration that *disables* NVIDIA entirely
  noNvidiaConfig = {
    # Tag this configuration so other modules can detect the disabled profile
    system.nixos.tags = [ "no-nvidia" ];

    # Black-list NVIDIA & nouveau modules
    boot.extraModprobeConfig = ''
      blacklist nouveau
      options nouveau modeset=0
    '';

    boot.blacklistedKernelModules = [
      "nouveau"
      "nvidia"
      "nvidia_drm"
      "nvidia_modeset"
    ];

    services.udev.extraRules = ''
      # Remove NVIDIA USB xHCI Host Controller devices, if present
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c0330", ATTR{power/control}="auto", ATTR{remove}="1"
      # Remove NVIDIA USB Type-C UCSI devices, if present
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c8000", ATTR{power/control}="auto", ATTR{remove}="1"
      # Remove NVIDIA Audio devices, if present
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x040300", ATTR{power/control}="auto", ATTR{remove}="1"
      # Remove NVIDIA VGA/3D controller devices
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", ATTR{power/control}="auto", ATTR{remove}="1"
    '';
  };
in
lib.mkMerge [
  # Base NVIDIA config (conditionally enabled)
  (lib.mkIf (!isNoNvidia) nvidiaConfig)

  # Specialisations (always defined regardless of base config)
  {
    specialisation = {
      # NVIDIA Only (dGPU always on). Use legion_cli hybrid-mode-disable to disable hybrid mode
      nvidia-only.configuration = {
        system.nixos.tags = [ "nvidia-only" ];
        hardware.nvidia.prime = {
          offload.enable = lib.mkForce false;
          offload.enableOffloadCmd = lib.mkForce false;
          sync.enable = lib.mkForce true;
        };
      };

      # NVIDIA with sunshine server
      nvidia-sunshine.configuration = {
        system.nixos.tags = [ "nvidia-sunshine" ];
      };

      # Disable NVIDIA completely
      no-nvidia.configuration = noNvidiaConfig;
    };
  }
]
