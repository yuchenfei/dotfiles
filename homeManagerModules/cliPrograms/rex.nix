{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
  linkConfig = import ../lib/link-config.nix config;

  rexPathInit = ''
    if [ -n "''${REX_BIN_DIR-}" ]; then
      export PATH="$REX_BIN_DIR:$PATH"
    fi
  '';
in
{
  xdg.configFile.rex.source = linkConfig "rex";

  programs = {
    zsh = lib.mkIf isDarwin {
      initContent = lib.mkBefore rexPathInit;
    };

    bash = lib.mkIf isLinux {
      initExtra = lib.mkBefore rexPathInit;
    };

    fish.interactiveShellInit = lib.mkAfter ''
      if set -q REX_BIN_DIR
        fish_add_path --path --prepend --move $REX_BIN_DIR
      end
    '';
  };
}
