{ osConfig, pkgs, ... }:
let
  theme = osConfig.my.themeConfig;
  panelLayout = theme.kde.panelLayout or "classic";
  karousel = pkgs.kdePackages.karousel.overrideAttrs {
    version = "0.18";
    src = pkgs.fetchFromGitHub {
      owner = "peterfajdiga";
      repo = "karousel";
      rev = "v0.18";
      hash = "sha256-+aaQXQFN/F6UEjfnuF85xcRZifTRJa35HHl3OkRgpjs=";
    };
    postPatch = ''
      patchShebangs run-ts.sh
      substituteInPlace Makefile \
        --replace-fail "build: lint test" "build: test" \
        --replace-fail "pnpm exec tsc" "tsc"
      substituteInPlace run-ts.sh \
        --replace-fail "pnpm exec tsc" "tsc"
    '';
  };
in
{
  home.packages = [ karousel ];

  programs.plasma.configFile.kwinrc = {
    Plugins.karouselEnabled = true;
    Script-karousel = {
      gapsInnerHorizontal = 8;
      gapsInnerVertical = 8;
      gapsOuterTop = 8;
      gapsOuterLeft = 8;
      gapsOuterRight = 8;
      gapsOuterBottom = if (panelLayout == "dock" || panelLayout == "nothing") then 22 else 8;
      windowRules = builtins.toJSON [
        {
          class = "(org\\.kde\\.)?plasmashell";
          tile = false;
        }
        {
          class = "(org\\.kde\\.)?polkit-kde-authentication-agent-1";
          tile = false;
        }
        {
          class = "(org\\.kde\\.)?kded6";
          tile = false;
        }
        {
          class = "(org\\.kde\\.)?kcalc";
          tile = false;
        }
        {
          class = "(org\\.kde\\.)?kfind";
          tile = true;
        }
        {
          class = "(org\\.kde\\.)?kruler";
          tile = false;
        }
        {
          class = "(org\\.kde\\.)?krunner";
          tile = false;
        }
        {
          class = "(org\\.kde\\.)?yakuake";
          tile = false;
        }
        {
          class = "wl-copy|wl-paste";
          caption = "wl-clipboard";
          tile = false;
        }
        {
          class = "steam";
          caption = "Steam Big Picture Mode";
          tile = false;
        }
        {
          class = "zoom";
          caption = "Zoom Cloud Meetings|zoom|zoom <2>";
          tile = false;
        }
        {
          class = "jetbrains-.*";
          caption = "splash";
          tile = false;
        }
        {
          class = "jetbrains-.*";
          caption = "Unstash Changes|Paths Affected by stash@.*";
          tile = true;
        }
        {
          class = "Emulator";
          tile = false;
        }
      ];
    }
    // (theme.kde.karousel or { });
  };
}
