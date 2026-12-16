# https://github.com/nix-darwin/nix-darwin/blob/master/modules/services/yabai/default.nix
# https://github.com/asmvik/yabai/blob/master/src/misc/service.h
# launchctl print gui/$(id -u)/org.nixos.yabai
# launchctl kickstart -t gui/$(id -u)/org.nixos.yabai

{ pkgs, user, ... }:
let
  errorLogFile = "/Users/${user}/Library/Logs/yabai/yabai.err.log";
  outLogFile = "/Users/${user}/Library/Logs/yabai/yabai.out.log";

  # Temporary override until yabai > 7.1.25 lands in nixpkgs:
  # includes #2799 (scripting-addition add_space pattern for macOS 26.6+ arm64).
  yabaiPkg = pkgs.yabai.overrideAttrs (_old: {
    version = "7.1.25-unstable-2026-12-03";
    src = pkgs.fetchFromGitHub {
      owner = "asmvik";
      repo = "yabai";
      rev = "b96339d1f8c2bbb45387154da830e96c987a116c";
      hash = "sha256-1/mI43/LfrhZnpi4IFuZPjKvYQFOJ7fwADxEbFlqcjw=";
    };
    doInstallCheck = false;
  });
in
{
  services.yabai = {
    enable = true;
    package = yabaiPkg;
    enableScriptingAddition = true; # SIP must be disabled
    # config file defined in home.nix
  };

  launchd.user.agents.yabai.serviceConfig = {
    ProcessType = "Interactive";
    StandardErrorPath = errorLogFile;
    StandardOutPath = outLogFile;
  };
}
