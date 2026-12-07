{
  description = "Prince's Flaky Tests";

  # This is the standard format for flake.nix.
  # `inputs` are the dependencies of the flake,
  # and `outputs` function will return all the build results of the flake.
  # Each item in `inputs` will be passed as a parameter to
  # the `outputs` function after being pulled and built.
  inputs = {
    # There are many ways to reference flake inputs.
    # The most widely used is `github:owner/name/reference`,
    # which represents the GitHub repository URL + branch/commit-id/tag.

    # Official NixOS package source, using nixos-unstable branch here
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Build the driver and CLI from the same live-graphics revision.
    legion-driver = {
      url = "github:Prn-Ice/LenovoLegionLinux?ref=design/live-graphics";
      flake = false;
    };

    # Lenovo Legion Linux frontend app and iGPU-only boot unit.
    legion-frontend = {
      url = "github:Prn-Ice/LenovoLegionLinuxFrontend";
    };

    # home-manager, used for managing user configuration
    home-manager = {
      url = "github:nix-community/home-manager";
      # The `follows` keyword in inputs is used for inheritance.
      # Here, `inputs.nixpkgs` of home-manager is kept consistent with
      # the `inputs.nixpkgs` of the current flake,
      # to avoid problems caused by different versions of nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nix-alien, used for running unpatched binaries on Nix/NixOS
    nix-alien.url = "github:thiagokokada/nix-alien";

    # set hardware config url
    # nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    # Battery monitor
    batmon.url = "github:6543/batmon";

    # Zen Browser, Firefox fork. Currently Unstable.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # MCP NixOS server for AI assistants
    mcp-nixos.url = "github:utensils/mcp-nixos";

    # Local web dashboard for beads (bd) issue trackers
    view-beads = {
      url = "github:Prn-Ice/beads-viewer";
    };

    # System-wide Base16 theming across DEs, GTK, Qt, and CLI apps
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative KDE Plasma 6 configuration
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Modern Qt6 SDDM login theme
    silentSDDM = {
      url = "github:uiriansan/SilentSDDM";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # `outputs` are all the build result of the flake.
  #
  # A flake can have many use cases and different types of outputs.
  #
  # parameters in function `outputs` are defined in `inputs` and
  # can be referenced by their names. However, `self` is an exception,
  # this special parameter points to the `outputs` itself(self-reference)
  #
  # The `@` syntax here is used to alias the attribute set of the
  # inputs's parameter, making it convenient to use inside the function.
  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # Default theme applied by .#nixos, .#nixos-kde, and .#nixos-gnome
      activeTheme = "psion";

      mkHost =
        {
          desktop,
          theme ? activeTheme,
        }:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };

          modules = [
            ./hosts/nixos
            ./hosts/nixos/system/desktop/${desktop}.nix

            inputs.stylix.nixosModules.stylix
            ./modules/theme
            {
              my = {
                inherit desktop theme;
              };
            }

            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "hm-backup";
                overwriteBackup = true;
                sharedModules = [ inputs.zen-browser.homeModules.beta ];
                extraSpecialArgs = { inherit inputs; };
                users.prnice = {
                  imports = [
                    ./modules/home-manager
                    ./modules/home-manager/desktop/${desktop}.nix
                  ];
                };
              };
            }
          ];
        };
    in
    {
      # Used by `nix develop` and VS Code's Nix Env Selector.
      devShells.x86_64-linux.default =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.mkShell {
          packages = with pkgs; [
            git
            nixfmt
          ];
        };

      nixosConfigurations = {
        # Default alias so `sudo nixos-rebuild switch --flake .#nixos` keeps working
        nixos = mkHost { desktop = "kde"; };
        nixos-kde = mkHost { desktop = "kde"; };
        nixos-gnome = mkHost { desktop = "gnome"; };
        nixos-kde-qogir = mkHost {
          desktop = "kde";
          theme = "qogir";
        };
        nixos-kde-catppuccin = mkHost {
          desktop = "kde";
          theme = "catppuccin-mocha";
        };
        nixos-gnome-qogir = mkHost {
          desktop = "gnome";
          theme = "qogir";
        };
        nixos-gnome-catppuccin = mkHost {
          desktop = "gnome";
          theme = "catppuccin-mocha";
        };
        nixos-kde-dracula = mkHost {
          desktop = "kde";
          theme = "dracula";
        };
        nixos-gnome-dracula = mkHost {
          desktop = "gnome";
          theme = "dracula";
        };
        nixos-kde-psion = mkHost {
          desktop = "kde";
          theme = "psion";
        };
        nixos-gnome-psion = mkHost {
          desktop = "gnome";
          theme = "psion";
        };
      };
    };
}
