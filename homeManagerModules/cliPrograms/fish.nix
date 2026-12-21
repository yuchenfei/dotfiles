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
        pi-local = "pi --agent-dir ~/.pi/agent-local";
        pir = "pi -e npm:pi-repl-mode --repl-mode only";
        pirp = "pi -e npm:pi-repl-mode --repl-mode pure";
        nix-system-clean = "nix-wipe && nix-clean && nix-optimise";
      }
      // lib.optionalAttrs isDarwin {
        drs = "sudo darwin-rebuild switch";
      }
      // lib.optionalAttrs isLinux {
        hms = "home-manager switch";
      };

      shellAliases = {
        cass = "FTUI_CJK_WIDTH=0 command cass";
        nix-optimise = "nix-store --optimise";
      }
      // lib.optionalAttrs isDarwin {
        nix-history = "nix profile history --profile /nix/var/nix/profiles/system";
        nix-wipe = "sudo nix profile wipe-history --older-than 7d --profile /nix/var/nix/profiles/system";
        nix-clean = "sudo nix-collect-garbage --delete-older-than 7d && nix-collect-garbage --delete-older-than 7d";
      }
      // lib.optionalAttrs isLinux {
        nix-history = "home-manager generations";
        nix-wipe = "home-manager expire-generations '-7 days'";
        nix-clean = "nix-collect-garbage --delete-older-than 7d";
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

  xdg.configFile."starship.toml".source = linkConfig "starship.toml";
}
