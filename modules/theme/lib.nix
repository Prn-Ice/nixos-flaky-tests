let
  themeFiles = builtins.readDir ./themes;
  endsWithNix = name: builtins.match ".*\\.nix" name != null;

  themeNames = map (name: builtins.substring 0 (builtins.stringLength name - 4) name) (
    builtins.filter (name: themeFiles.${name} == "regular" && endsWithNix name) (
      builtins.attrNames themeFiles
    )
  );

  themeAliases = {
    catppuccin-mocha = "catppuccin";
  };
in
{
  inherit themeNames themeAliases;

  mkThemeHosts =
    mkHost:
    builtins.listToAttrs (
      builtins.concatMap (
        themeName:
        let
          suffix = themeAliases.${themeName} or themeName;
        in
        map
          (desktop: {
            name = "nixos-${desktop}-${suffix}";
            value = mkHost {
              inherit desktop;
              theme = themeName;
            };
          })
          [
            "kde"
            "gnome"
          ]
      ) themeNames
    );

  mkHelpers =
    { lib, pkgs }:
    {
      stripNonColorSchemeStyles = dir: ''
        find ${dir} -name '*.svg' -exec \
          perl -0777 -i -pe 's#<style\b(?![^>]*id="current-color-scheme")[^>]*(?:/>|>.*?</style>)##gs' {} +
      '';

      stripNonColorSchemeStylesSvgz = dir: ''
        for f in $(find ${dir} -name '*.svgz'); do
          gzip -dc "$f" | perl -0777 -pe 's#<style\b(?![^>]*id="current-color-scheme")[^>]*(?:/>|>.*?</style>)##gs' | gzip -cn > "$f.tmp"
          mv "$f.tmp" "$f"
        done
      '';

      mkAuroraeMetadata =
        {
          id,
          name ? id,
          author ? "Vince Liuice",
          email ? null,
          description ? "${name} window decorations",
          license ? "GPL-3.0-only",
          version ? "1.0",
        }:
        builtins.toJSON {
          KPackageStructure = "aurorae";
          KPlugin = {
            Authors = [
              ({ Name = author; } // lib.optionalAttrs (email != null) { Email = email; })
            ];
            Category = "Plasma 6 Window Decorations";
            Description = description;
            EnabledByDefault = true;
            Id = id;
            License = license;
            Name = name;
            ServiceTypes = [ "aurorae" ];
            Version = version;
          };
        };

      mkPlasmaMetadata =
        {
          id,
          name ? id,
          author ? "Vince Liuice",
          email ? null,
          description ? "${name} Plasma theme",
          license ? "GPL-3.0-only",
          version ? "1.0",
        }:
        builtins.toJSON {
          KPackageStructure = "Plasma/Theme";
          KPlugin = {
            Authors = [
              ({ Name = author; } // lib.optionalAttrs (email != null) { Email = email; })
            ];
            Category = "Plasma Theme";
            Description = description;
            EnabledByDefault = true;
            Id = id;
            License = license;
            Name = name;
            ServiceTypes = [ "Plasma/Theme" ];
            Version = version;
          };
        };

      mkCustomSddm =
        {
          theme,
          package,
          testName,
          extraPackages ? [ ],
        }:
        let
          allExtraPackages =
            (with pkgs.kdePackages; [
              qt5compat
              qtdeclarative
              qtimageformats
              qtsvg
            ])
            ++ extraPackages;

          sddmWrapped = pkgs.kdePackages.sddm.override {
            extraPackages = allExtraPackages ++ [
              pkgs.kdePackages.layer-shell-qt
              pkgs.kdePackages.qtwayland
            ];
          };
        in
        {
          testPackage =
            pkgs.runCommand testName
              {
                nativeBuildInputs = [ pkgs.makeWrapper ];
              }
              ''
                makeWrapper ${sddmWrapped}/bin/sddm-greeter-qt6 $out/bin/${testName} \
                  --add-flags "--test-mode --theme ${package}/share/sddm/themes/${theme}"
              '';

          sddm = {
            type = "custom";
            inherit theme package;
            extraPackages = allExtraPackages;
          };
        };

      mkSilentSddm =
        {
          preset ? "default",
          bg,
          surface,
          border ? surface,
          fg,
          accent,
          accentFg ? "#ffffff",
          dateColor ? fg,
          warningColor ? "#fdbc4b",
          errorColor ? "#da4453",
          extraSettings ? { },
        }:
        let
          menuButtonColors = {
            background-color = accent;
            active-background-opacity = 0.9;
            content-color = fg;
            active-content-color = accentFg;
          };
        in
        {
          inherit preset;
          settings = lib.recursiveUpdate {
            "General".background-fill = bg;
            "LoginScreen".background-color = bg;
            "LockScreen.Clock".color = fg;
            "LockScreen.Date".color = dateColor;
            "LockScreen.Message".color = fg;
            "LoginScreen.LoginArea.Avatar" = {
              active-border-size = 2;
              active-border-color = accent;
              inactive-border-color = border;
            };
            "LoginScreen.LoginArea.Username".color = fg;
            "LoginScreen.LoginArea.PasswordInput" = {
              content-color = fg;
              background-color = surface;
              background-opacity = 0.85;
              border-size = 1;
              border-color = accent;
            };
            "LoginScreen.LoginArea.LoginButton" = {
              background-color = surface;
              background-opacity = 0.85;
              active-background-color = accent;
              active-background-opacity = 1.0;
              content-color = fg;
              active-content-color = accentFg;
            };
            "LoginScreen.LoginArea.Spinner".color = accent;
            "LoginScreen.LoginArea.WarningMessage" = {
              normal-color = fg;
              warning-color = warningColor;
              error-color = errorColor;
            };
            "LoginScreen.MenuArea.Popups" = {
              background-color = bg;
              background-opacity = 0.92;
              active-option-background-color = surface;
              active-option-background-opacity = 1.0;
              content-color = fg;
              active-content-color = accent;
              border-size = 1;
              border-color = border;
            };
            "LoginScreen.MenuArea.Session" = menuButtonColors;
            "LoginScreen.MenuArea.Layout" = menuButtonColors;
            "LoginScreen.MenuArea.Keyboard" = menuButtonColors;
            "LoginScreen.MenuArea.Power" = menuButtonColors;
            "LoginScreen.VirtualKeyboard" = {
              background-color = bg;
              background-opacity = 0.9;
              key-color = surface;
              key-opacity = 0.95;
              key-content-color = fg;
              key-active-background-color = border;
              key-active-opacity = 1.0;
              selection-background-color = accent;
              selection-content-color = accentFg;
              primary-color = accent;
            };
            "Tooltips" = {
              content-color = fg;
              background-color = bg;
              background-opacity = 0.92;
            };
          } extraSettings;
        };
    };
}
