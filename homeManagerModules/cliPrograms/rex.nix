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

  # Keep Rex server listening on the host Tailscale/Headscale tailnet (:7297)
  launchd.agents.rex-server = lib.mkIf isDarwin {
    enable = true;
    config = {
      ProgramArguments = [
        "${config.home.homeDirectory}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
        "server"
        "run"
        "--listen"
        "unix://${config.home.homeDirectory}/Library/Application%20Support/rex/server.sock"
        "--extra-listen"
        "tailnet://:7297"
        "--tailscaled-socket"
        "/var/run/tailscaled.socket"
        "--websocket-origin-pattern"
        "https://rex.superlogical.com"
        "--log-max-size"
        "50MiB"
        "--max-sessions"
        "64"
        "--max-blocks"
        "1024"
        "--max-windows"
        "64"
        "--max-panes"
        "64"
        "--log-format"
        "text"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 5;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/rex-server.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/rex-server.log";
      EnvironmentVariables = {
        PATH = "/run/current-system/sw/bin:/etc/profiles/per-user/${config.home.username}/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      };
    };
  };

  # 临时方案：Rex 1.0.1 尚未启用 init.lua 中的 rex.on，常驻运行 auto-session-name.lua
  launchd.agents.rex-auto-session-name = lib.mkIf isDarwin {
    enable = true;
    config = {
      ProgramArguments = [
        "${config.home.homeDirectory}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
        "do"
        "--all"
        "--autostart=false"
        "${config.home.homeDirectory}/.config/rex/auto-session-name.lua"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 5;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/rex-auto-session-name.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/rex-auto-session-name.log";
      EnvironmentVariables = {
        HOME = config.home.homeDirectory;
        PATH = "/run/current-system/sw/bin:/etc/profiles/per-user/${config.home.username}/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      };
    };
  };
}
