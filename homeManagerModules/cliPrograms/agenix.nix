# https://github.com/ryantm/agenix

{
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    inputs.agenix.homeManagerModules.default
  ];

  home.packages = [
    inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
