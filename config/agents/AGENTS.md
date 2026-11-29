# Global Agent Preferences

## Global CLI Tool Management

- Prefer `bun` (`bun add -g` / `bun update -g`) for installing and upgrading global JS/TS CLI tools, instead of `npm -g`, `yarn global`, or `pnpm -g`.
- Prefer `uv` (`uv tool install` / `uv tool upgrade` / `uvx`) for installing and upgrading global Python CLI tools, instead of `pip install --user` or `pipx`.
- Inside a project repository, follow the project's own package manager and lockfile.
