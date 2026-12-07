# Source:
# https://nixos.wiki/wiki/Hibernation
# https://discourse.nixos.org/t/is-it-possible-to-hibernate-with-swap-file/2852/5
{ pkgs, ... }: {
  # Suspend first then hibernate when closing the lid
  services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";

  # Use s2idle (platform-level idle) for suspend
  boot.kernelParams = [ "mem_sleep_default=s2idle" ];

  # Define time delay for hibernation
  systemd.sleep.settings = {
    "Sleep" = {
      HibernateDelaySec = "30m";
      # Keep systemd's default platform mode when NVIDIA is attached to avoid
      # NVIDIA/open-gpu-kernel-modules#1486 in nv_pci_shutdown().
      # When NVIDIA is detached in hybrid-igpu-only mode, legion-graphics
      # writes "shutdown" to /sys/power/disk in pre-sleep to bypass ACPI _PTS(4).
      SuspendState = "mem";
    };
  };

  # Wire NVIDIA power management services into suspend-then-hibernate.
  # The driver uses kernel suspend notifiers (NVreg_UseKernelSuspendNotifiers=1),
  # so these units only enforce ordering. systemd 261.2 refuses services without
  # an ExecStart, so keep them valid no-op oneshot units.
  systemd.services.nvidia-suspend = {
    before = [ "systemd-suspend-then-hibernate.service" ];
    requiredBy = [ "systemd-suspend-then-hibernate.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.coreutils}/bin/true";
    };
  };
  systemd.services.nvidia-resume = {
    after = [ "systemd-suspend-then-hibernate.service" ];
    wantedBy = [ "systemd-suspend-then-hibernate.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.coreutils}/bin/true";
    };
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 32 * 1024; # 32GB in MB
    }
  ];
}
