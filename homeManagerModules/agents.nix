{ config, ... }:
let
  linkConfig = import ./lib/link-config.nix config;
in
{
  home.file.".agents/AGENTS.md".source = linkConfig "agents/AGENTS.md";
  home.file.".pi/agent/AGENTS.md".source = linkConfig "agents/AGENTS.md";

  home.sessionVariables = {
    POWERLINE_NERD_FONTS = "1";
  };
}
