{ config, pkgs, ... }:
{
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
