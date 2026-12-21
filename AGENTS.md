# Dotfiles Guidelines

Personal Nix flakes repository (`nix-darwin` + Home Manager) managing three hosts:

- `MAC-YCF` (`aarch64-darwin`, `hosts/mac-ycf/`): nix-darwin + embedded Home Manager, Homebrew, agenix, desktop tools (Kitty, yabai, skhd, SketchyBar).
- `yuchenfei@ubuntu-ycf` (`x86_64-linux`, `hosts/ubuntu-ycf/`): standalone Home Manager with full CLI setup.
- `yuchenfei@Voron` (`aarch64-linux`, `hosts/voron/`): standalone Home Manager minimal setup (`NVIM_PROFILE=lite`).

## Layout

- `darwinModules/`: shared macOS system modules.
- `homeManagerModules/`: reusable CLI/GUI modules (`cliPrograms/`, `guiPrograms/`) and `lib/link-config.nix`.
- `config/`: raw application configs. Most are live-symlinked into `~/.config/` via `mkOutOfStoreSymlink` (`link-config.nix`), so edits take effect immediately for running apps without a rebuild.
- `scripts/macOS/`: macOS helper scripts.
- `secrets/`: agenix-encrypted secrets and recipient rules in `agenix-rules.nix`.

## Build & Verify

Build without activating unless explicitly asked to switch (run on matching platform):

- macOS build: `darwin-rebuild build --flake .#MAC-YCF` (activate: `sudo darwin-rebuild switch --flake .#MAC-YCF`)
- Linux build: `nix build '.#homeConfigurations."yuchenfei@ubuntu-ycf".activationPackage'` (or `yuchenfei@Voron`; activate: `home-manager switch --flake '.#yuchenfei@ubuntu-ycf'`)
- When changing package providers in a shared module, verify each affected host resolves to exactly one intended provider. For Homebrew, check the generated Brewfile for a single declaration of the formula.
- Nix lint/format: `nixfmt`, `statix check`
- Lua/TOML format: `stylua` (respect per-dir `.stylua.toml`), `taplo` (`config/yazi/.taplo.toml`)
- Shell scripts: `bash -n scripts/macOS/<script>.sh`
- Neovim (`config/nvim/`): uses built-in `vim.pack` (`nvim-pack-lock.json`); test shared changes in both `nvim` and `NVIM_PROFILE=lite nvim`.

## Conventions & Guardrails

- Place reusable tool configs in `homeManagerModules/` named after the app; keep host overrides in `hosts/<host>/`.
- Yazi plugins are managed outside Nix by `ya` (`config/yazi/package.toml`)—do not move them into Home Manager.
- Never commit plaintext keys, tokens, or decrypted secrets; use the `secrets/` agenix workflow.
- Avoid updating `flake.lock` or touching unrelated hosts/packages unless requested.
- Commits follow Conventional Commits (e.g., `feat(nvim): ...`, `fix(home): ...`).

## Local Overlay (`AGENTS.local.md`)

`AGENTS.local.md` is git-ignored and loaded as a per-machine overlay on top of this file. Keep shared, repository-tracked conventions in `AGENTS.md`; use `AGENTS.local.md` only for machine-specific, non-Git context, and never store plaintext passwords, API keys, or tokens in it (reference agenix/Keychain or secret paths instead).

Suggested sections:

- **Local Services & Ports**: manually deployed services, loopback/LAN addresses and ports, service manager (`launchctl`, `brew services`, Docker, systemd), and config paths.
- **Non-Nix Tools & Paths**: local tools or runtime paths managed outside Nix/Home Manager.
- **Guardrails & Debugging Notes**: services that should not be restarted casually, host-specific quirks, or temporary debugging notes.
