{
  pkgs,
  user,
  ...
}:
{
  imports = [
    ../../homeManagerModules/profiles/full.nix
    ./bash.nix
  ];

  home = {
    packages = with pkgs; [
      curl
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

  programs.gcc.enable = true;
}
