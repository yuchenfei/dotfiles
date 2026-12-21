# Global Agent Preferences

## Global CLI Tool Management

- Prefer `bun` (`bun add -g` / `bun update -g`) for installing and upgrading global JS/TS CLI tools, instead of `npm -g`, `yarn global`, or `pnpm -g`.
- Prefer `uv` (`uv tool install` / `uv tool upgrade` / `uvx`) for installing and upgrading global Python CLI tools, instead of `pip install --user` or `pipx`.
- Inside a project repository, follow the project's own package manager and lockfile.

## Agent Skills

- Prefer the installed `skills` CLI (skills.sh) for third-party skills. Check `skills ls` (project) or `skills ls -g` (global) before updates or removals, and target only the requested scope and agents.
- Maintain personal skills in `~/Knowledge/.skills/` and link them into `~/.agents/skills/`.

## Git Commits

- When asked to commit, use `gac -os -y` by default unless the repository specifies otherwise.
- Review the staged diff before invoking `gac` and ensure it contains only intended changes.
- If `gac` fails or is unavailable, report the issue instead of silently switching to a manual commit message.
