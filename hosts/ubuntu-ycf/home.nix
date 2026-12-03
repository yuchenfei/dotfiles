{
  pkgs,
  user,
  ...
}:
{
  imports = [
    ../../homeManagerModules/agents.nix
    ../../homeManagerModules/catppuccin.nix
    ../../homeManagerModules/cliPrograms/bat.nix
    ../../homeManagerModules/cliPrograms/curl.nix
    ../../homeManagerModules/cliPrograms/eza.nix
    ../../homeManagerModules/cliPrograms/fastfetch.nix
    ../../homeManagerModules/cliPrograms/fd.nix
    ../../homeManagerModules/cliPrograms/fish.nix
    ../../homeManagerModules/cliPrograms/fnm.nix
    ../../homeManagerModules/cliPrograms/fzf.nix
    ../../homeManagerModules/cliPrograms/gcc.nix
    ../../homeManagerModules/cliPrograms/gh.nix
    ../../homeManagerModules/cliPrograms/git.nix
    ../../homeManagerModules/cliPrograms/home-manager.nix
    ../../homeManagerModules/cliPrograms/jq.nix
    ../../homeManagerModules/cliPrograms/lua.nix
    ../../homeManagerModules/cliPrograms/nix.nix
    ../../homeManagerModules/cliPrograms/nvim.nix
    ../../homeManagerModules/cliPrograms/ripgrep.nix
    ../../homeManagerModules/cliPrograms/tmux.nix
    ../../homeManagerModules/cliPrograms/uv.nix
    ../../homeManagerModules/cliPrograms/yazi.nix
    ../../homeManagerModules/cliPrograms/zoxide.nix

    ./bash.nix
  ];

  home = {
    packages = with pkgs; [
      gnumake
      maple-mono.NF-CN-unhinted
    ];
    file.".terminfo".source = "${pkgs.kitty.terminfo}/share/terminfo";
    file.".terminfo".recursive = true;
    username = "${user}";
    homeDirectory = "/home/${user}";
    sessionPath = [ "$HOME/.local/bin" ];
    stateVersion = "25.11";
  };

  fonts.fontconfig.enable = true;

  xdg.enable = true;
}
