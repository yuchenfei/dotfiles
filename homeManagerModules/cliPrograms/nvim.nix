{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  linkConfig = import ../lib/link-config.nix config;
in
{
  imports = [ ../options.nix ];

  custom.homebrew.brews = lib.mkIf isDarwin [ "neovim" ];

  home.packages = [
    pkgs.tree-sitter # CLI used by nvim-treesitter to install parsers
  ]
  ++ lib.optional (!isDarwin) pkgs.neovim;

  xdg.configFile.nvim.source = linkConfig "nvim";
}
