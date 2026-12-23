{
  config,
  lib,
  pkgs,
  user,
  ...
}:
let
  linkConfig = import ../../homeManagerModules/lib/link-config.nix config;
in
{
  imports = [
    ../../homeManagerModules/profiles/full.nix
    ../../homeManagerModules/cliPrograms/agenix.nix
    ../../homeManagerModules/cliPrograms/gitleaks.nix
    ../../homeManagerModules/cliPrograms/rex.nix
    ../../homeManagerModules/guiPrograms/kitty.nix

    ./rex-server.nix
    ./sketchybar.nix
    ./skhd.nix
    ./ssh.nix
    ./wallpaper-cleanup.nix
  ];

  home = {
    packages = with pkgs; [
      # Media tools
      oxipng
      pngpaste

      # Battery management
      aldente

      # Networking
      doggo
      ifstat-legacy

      # Disk & file utilities
      dust
      gdu
      jless
      fx
      most

      # Display & audio control
      monitorcontrol

      # Development tools
      # clang  # This will cause cargo install errors
      gnumake
      rtk
      rustup
    ];
    sessionVariables = {
      EDITOR = "nvim";
      BUN_INSTALL = "$HOME/.bun";
    };
    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.bun/bin"
      "$HOME/.cargo/bin"
      "/Applications/Magpie.app/Contents/MacOS"
    ];
    username = "${user}";
    homeDirectory = "/Users/${user}";
    stateVersion = "25.05";
  };

  # Interactive shells already run brew shellenv. Keep Nix first for commands.
  programs = {
    zsh.envExtra = ''
      if [[ ! -o interactive ]]; then
        [[ :$PATH: == *:/opt/homebrew/bin:* ]] || path+=(/opt/homebrew/bin)
        [[ :$PATH: == *:/opt/homebrew/sbin:* ]] || path+=(/opt/homebrew/sbin)
      fi
    '';
    btop.enable = true;
  };

  xdg.configFile =
    lib.genAttrs
      [
        ".markdownlint-cli2.jsonc"
        "yabai"
      ]
      (name: {
        source = linkConfig name;
      });

  age.identityPaths = [ "${config.home.homeDirectory}/.ssh/id_ed25519" ];

  programs.fish.completions.hermes = ''
    if command -sq hermes
      hermes completion fish | source
    end
  '';
}
