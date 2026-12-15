{
  imports = [
    ./base.nix
    ../agents.nix
    ../catppuccin.nix
    ../cliPrograms/eza.nix
    ../cliPrograms/fastfetch.nix
    ../cliPrograms/fish.nix
    ../cliPrograms/fnm.nix
    ../cliPrograms/tmux.nix
    ../cliPrograms/uv.nix
    ../cliPrograms/yazi.nix
  ];

  programs = {
    bat.enable = true;
    fzf.enable = true;
    gh.enable = true;
    gh-dash.enable = true;
    jq.enable = true;
    zoxide.enable = true;
  };
}
