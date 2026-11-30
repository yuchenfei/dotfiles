{
  pkgs,
  config,
  lib,
  ...
}:
let
  linkConfig = import ../lib/link-config.nix config;

  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;

  launchFish = ''
    # Agent launchers can run an interactive shell with -c inside a PTY.
    if [[ $- == *i* && -t 0 && -t 1 && -z ''${ZSH_EXECUTION_STRING-} && -z ''${BASH_EXECUTION_STRING-} ]] &&
       [[ $(ps -o command= -p "$PPID" | awk '{print $1}') != 'fish' ]]
    then
        exec fish -l
    fi
  '';
in
{
  programs = {
    zsh = lib.mkIf isDarwin {
      enable = true;
      dotDir = "${config.xdg.configHome}/zsh";
      initContent = launchFish;
    };

    bash = lib.mkIf isLinux {
      enable = true;
      initExtra = launchFish;
    };

    fish = {
      enable = true;

      shellAbbrs = {
        nix-system-clean = "nix-wipe && nix-clean && nix-optimise";
      }
      // lib.optionalAttrs isDarwin {
        drs = "sudo darwin-rebuild switch";
      }
      // lib.optionalAttrs isLinux {
        hms = "home-manager switch";
      };

      shellAliases = {
        nix-history = "nix profile history --profile /nix/var/nix/profiles/system";
        nix-wipe = "sudo nix profile wipe-history --older-than 7d --profile /nix/var/nix/profiles/system";
        nix-clean = "sudo nix-collect-garbage --delete-older-than 7d && nix-collect-garbage --delete-older-than 7d";
        nix-optimise = "nix-store --optimise";
      };

      interactiveShellInit = ''
        set fish_greeting # Disable greeting
      '';

      plugins = map (n: {
        name = n;
        inherit (pkgs.fishPlugins.${n}) src;
      }) [ "fzf-fish" ];
    };

    starship.enable = true;
  };

  catppuccin.starship.enable = false;
  xdg.configFile."starship.toml".source = linkConfig "starship.toml";
}
