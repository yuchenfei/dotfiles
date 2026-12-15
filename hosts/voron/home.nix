{ user, pkgs, ... }:
{
  imports = [ ../../homeManagerModules/profiles/base.nix ];

  programs.gcc.enable = true;

  home = {
    packages = with pkgs; [
      bash-language-server
    ];
    sessionVariables = {
      NVIM_PROFILE = "lite";
      EDITOR = "nvim";
    };
    username = user;
    homeDirectory = "/home/${user}";
    stateVersion = "26.05";
  };

  programs.bash = {
    enable = true;
    shellAliases.hms = "home-manager switch";
  };
}
