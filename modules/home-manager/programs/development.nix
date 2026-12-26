{ pkgs, inputs, ... }:
let
  viewBeads =
    inputs.view-beads.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
      (old: {
        npmDeps = old.npmDeps.overrideAttrs {
          outputHash = "sha256-u5QON0kbf94Z8ryLc0lyIiuBCjzBMEN+KAmNgsNRcX4=";
        };
      });
in
{
  home.packages = with pkgs; [
    # MCP server for NixOS
    # Broken build: python3.14-fastmcp-3.4.7 fails TestOAuthProxyStorage::test_storage_data_structure
    # mcp-nixos

    # AI coding agent memory system
    beads

    # Local dashboard for beads (bd) issue trackers
    viewBeads

    # AI coding assistant
    opencode
    antigravity-cli
    codex

    # Google Antigravity desktop app (agent workspace)
    antigravity-hub

    # Broken build
    # jetbrains.idea-community

    # javascript runtime (provides node, npm, npx globally)
    nodejs

    # networking tools
    ngrok # a tunneling HTTP proxy
    httpie # a command-line HTTP client
    acli # Atlassian Command Line Interface
  ];
}
