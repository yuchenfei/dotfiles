{
  config,
  inputs,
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
    ../../homeManagerModules/agents.nix
    ../../homeManagerModules/catppuccin.nix
    ../../homeManagerModules/cliPrograms/agenix.nix
    ../../homeManagerModules/cliPrograms/bat.nix
    ../../homeManagerModules/cliPrograms/btop.nix
    ../../homeManagerModules/cliPrograms/eza.nix
    ../../homeManagerModules/cliPrograms/fastfetch.nix
    ../../homeManagerModules/cliPrograms/fd.nix
    ../../homeManagerModules/cliPrograms/fish.nix
    ../../homeManagerModules/cliPrograms/fnm.nix
    ../../homeManagerModules/cliPrograms/fzf.nix
    ../../homeManagerModules/cliPrograms/gh.nix
    ../../homeManagerModules/cliPrograms/git.nix
    ../../homeManagerModules/cliPrograms/gitleaks.nix
    ../../homeManagerModules/cliPrograms/home-manager.nix
    ../../homeManagerModules/cliPrograms/jq.nix
    ../../homeManagerModules/cliPrograms/lua.nix
    ../../homeManagerModules/cliPrograms/nix.nix
    ../../homeManagerModules/cliPrograms/nvim.nix
    ../../homeManagerModules/cliPrograms/rex.nix
    ../../homeManagerModules/cliPrograms/ripgrep.nix
    ../../homeManagerModules/cliPrograms/tmux.nix
    ../../homeManagerModules/cliPrograms/uv.nix
    ../../homeManagerModules/cliPrograms/yazi.nix
    ../../homeManagerModules/cliPrograms/zoxide.nix
    ../../homeManagerModules/guiPrograms/kitty.nix

    ./sketchybar.nix
    ./skhd.nix
    ./ssh.nix
  ];

  home = {
    packages = with pkgs; [
      # Media tools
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
      "/Applications/Obsidian.app/Contents/MacOS"
      "/Applications/Magpie.app/Contents/MacOS"
    ];
    username = "${user}";
    homeDirectory = "/Users/${user}";
    stateVersion = "25.05";
  };

  xdg.enable = true;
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

  # Periodically prune leaked wallpaper .bmp caches and stale Index.plist Space entries
  launchd.agents.cleanup-wallpaper-cache = {
    enable = true;
    config = {
      ProgramArguments = [
        (toString (
          pkgs.writeShellScript "cleanup-wallpaper-cache" ''
            cache_dir="${config.home.homeDirectory}/Library/Containers/com.apple.wallpaper.agent/Data/Library/Caches/com.apple.wallpaper.caches/extension-com.apple.wallpaper.extension.image"
            if [ -d "$cache_dir" ]; then
              /usr/bin/find "$cache_dir" -maxdepth 1 -type f -name '*.bmp' -mmin +360 -delete
            fi

            yabai_bin="/run/current-system/sw/bin/yabai"
            index_plist="${config.home.homeDirectory}/Library/Application Support/com.apple.wallpaper/Store/Index.plist"
            if [ -x "$yabai_bin" ] && [ -f "$index_plist" ] && [ -x /usr/bin/python3 ]; then
              rc=0
              /usr/bin/python3 - "$yabai_bin" "$index_plist" <<'PY' || rc=$?
            import json, os, plistlib, subprocess, sys, tempfile

            yabai_bin, index_plist = sys.argv[1], sys.argv[2]
            try:
                raw = subprocess.check_output([yabai_bin, "-m", "query", "--spaces"], stderr=subprocess.DEVNULL, timeout=5)
                active = {s["uuid"] for s in json.loads(raw) if "uuid" in s}
            except Exception:
                sys.exit(0)

            if not active:
                sys.exit(0)

            with open(index_plist, "rb") as f:
                data = plistlib.load(f)

            spaces = data.get("Spaces")
            if not isinstance(spaces, dict):
                sys.exit(0)

            stale_count = sum(1 for k in spaces if k not in active)
            if stale_count <= 20:
                sys.exit(0)

            data["Spaces"] = {k: v for k, v in spaces.items() if k in active}
            parent = os.path.dirname(index_plist)
            fd, tmp_path = tempfile.mkstemp(prefix=".Index.plist.", dir=parent)
            try:
                with os.fdopen(fd, "wb") as f:
                    plistlib.dump(data, f, fmt=plistlib.FMT_BINARY)
                os.replace(tmp_path, index_plist)
            except Exception:
                if os.path.exists(tmp_path):
                    os.unlink(tmp_path)
                raise
            sys.exit(42)
            PY
              if [ "$rc" -eq 42 ]; then
                /usr/bin/killall WallpaperAgent 2>/dev/null || true
              fi
            fi
          ''
        ))
      ];
      RunAtLoad = true;
      StartInterval = 21600; # every 6 hours
      LowPriorityIO = true;
      ProcessType = "Background";
    };
  };
}
