{ config, ... }:
{
  # Keep Rex server listening on the host Tailscale/Headscale tailnet (:7297)
  launchd.agents.rex-server = {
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
  launchd.agents.rex-auto-session-name = {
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
