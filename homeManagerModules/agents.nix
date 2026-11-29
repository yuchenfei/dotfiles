{ config, ... }:
let
  linkConfig = import ./lib/link-config.nix config;
in
{
  home.file.".agents/AGENTS.md".source = linkConfig "agents/AGENTS.md";
}
