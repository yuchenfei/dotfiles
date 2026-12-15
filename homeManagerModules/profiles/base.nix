{
  imports = [
    ../options.nix
    ../cliPrograms/git.nix
    ../cliPrograms/home-manager.nix
    ../cliPrograms/lua.nix
    ../cliPrograms/nix.nix
    ../cliPrograms/nvim.nix
  ];

  xdg.enable = true;

  programs = {
    fd.enable = true;
    ripgrep.enable = true;
  };
}
