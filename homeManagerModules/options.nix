{ lib, ... }:
{
  options.custom.homebrew.brews = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Homebrew formula names to install through nix-darwin.";
  };
}
