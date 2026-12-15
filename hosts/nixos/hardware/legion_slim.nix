{
  lib,
  config,
  pkgs,
  inputs,
  ...
}:
{
  # Install the Legion Linux frontend app, lsof, and iGPU-only boot unit.
  imports = [ inputs.legion-frontend.nixosModules.default ];

  # Both the CLI and the kernel module inherit the locked legion-driver source.
  nixpkgs.overlays = [
    (
      final: prev:
      let
        # Wrap the flake input so the source carries the "source" name that
        # nixpkgs' lenovo-legion-module sourceRoot ("${src.name}/kernel_module")
        # expects from fetchFromGitHub-style sources.
        lenovo-legion-src = lib.cleanSourceWith {
          src = inputs.legion-driver;
          name = "source";
        };
      in
      rec {
        lenovo-legion = prev.lenovo-legion.overrideAttrs (old: {
          src = lenovo-legion-src;
          version = "0.1.8-${inputs.legion-driver.shortRev}";

          propagatedBuildInputs = with pkgs; [
            python3Packages.qt6.qtbase
            python3Packages.pyqt6
            python3Packages.argcomplete
            python3Packages.pyyaml
            python3Packages.darkdetect
            libxcb
            python3Packages.pillow
          ];

          postPatch = ''
            substituteInPlace legion_linux/legion.py \
              --replace-fail "/etc/legion_linux" "$out/share/legion_linux"
            substituteInPlace legion_linux/legion_gui.desktop \
              --replace-fail "Icon=/usr/share/pixmaps/legion_logo.png" "Icon=legion_logo"
          '';
        });
      }
    )
  ];

  boot.extraModulePackages = [
    (config.boot.kernelPackages.lenovo-legion-module.overrideAttrs (old: {
      # The driver's custom install target copies only legion-laptop.ko.
      # Use Kbuild's installer so kmodigest also installs the .ko.cer file
      # required by nixpkgs' external-module aggregator.
      makeFlags = old.makeFlags ++ [
        "INSTALL_MOD_PATH=${placeholder "out"}"
        "INSTALL_MOD_DIR=kernel/drivers/platform/x86"
        "DEPMOD=true"
      ];
      installFlags = [
        "-C"
        "${config.boot.kernelPackages.kernel.dev}/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/build"
        "M=$(PWD)"
      ];
      installTargets = [ "modules_install" ];
    }))
    config.boot.kernelPackages.zenpower
  ];

  # Request PSP ownership of the amplifier I2C bus on this model only.
  boot.kernelPatches = [
    {
      name = "legion-slim-amdpsp-i2c";
      patch = ./legion-slim-amdpsp-i2c.patch;
      structuredExtraConfig = {
        CRYPTO_DEV_CCP_DD = lib.kernel.yes;
        I2C_DESIGNWARE_AMDPSP = lib.kernel.yes;
      };
    }
  ];

  boot.kernelModules = [
    "legion_laptop"
    "zenpower"
  ];

  boot.blacklistedKernelModules = [
    "k10temp"
  ];

  environment.systemPackages = with pkgs; [
    lenovo-legion
  ];

  system.activationScripts.disableHybridMode =
    lib.mkIf (lib.elem "nvidia-only" config.system.nixos.tags)
      {
        text = ''
          echo "nvidia-only tag detected, disabling hybrid graphics mode..."
          ${pkgs.lenovo-legion}/bin/legion_cli hybrid-mode-disable
        '';
        deps = [ "users" ];
      };

  system.activationScripts.enableHybridMode =
    lib.mkIf (lib.elem "no-nvidia" config.system.nixos.tags)
      {
        text = ''
          echo "no-nvidia tag detected, enabling hybrid graphics mode..."
          ${pkgs.lenovo-legion}/bin/legion_cli hybrid-mode-enable
        '';
        deps = [ "users" ];
      };
}

# TODO:
# - Fix hybrid mode activation script
# - Alternative to disabled amp

# With the kernel module loaded, power-profiles change in response to FN+Q
# Needs a restart if you make changes to the module
