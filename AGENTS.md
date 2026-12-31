# dotfiles — AI Development & Sync Guidelines

> **Purpose**: hard rules for maintaining and syncing this Dotter-managed dotfiles repository. Read this, then read `.dotter/global.toml` and the target config — the source wins.

---

## 1. Repository layout & source of truth

```text
.dotter/global.toml        # tracked package definitions, groups, and symlink targets
.dotter/local.toml.example # tracked template for machine-local selection
.dotter/local.toml         # gitignored machine-local active packages
.dotter/cache.toml         # gitignored Dotter deployment state
configs/<app>/             # tracked user-space configs deployed via symlinks
system/<app>/              # tracked root-owned configs (e.g. /etc/keyd)
scripts/                   # helpers for system configs, fonts, tmux plugins, and WSL
```

- Edit configs inside `configs/<app>/` or `system/<app>/`, never only in temporary backups.
- Do not maintain a duplicate package inventory here; `.dotter/global.toml` is the source of truth.
- `default_target_type = "symbolic"` is set globally in `.dotter/global.toml`, so files with `{{` syntax are symlinked rather than parsed as Handlebars templates unless `type = "template"` is explicitly specified.

## 2. Core Dotter commands

```bash
dotter deploy --dry-run    # preview symlink additions, updates, and removals
dotter deploy              # apply symlinks and clean up stale links
dotter undeploy --dry-run  # preview removing managed symlinks
```

- Always run `dotter deploy --dry-run` before `dotter deploy`.
- Never pass `--force` blindly. If a target file already exists and is not managed by Dotter, diff it against `configs/<app>/` first so live edits are never overwritten.

## 3. Adding or syncing a dotfile

1. **Check for secrets first.** Never commit API keys, tokens, passwords, or private keys. (For example, keep shell secrets in an untracked file like `~/.config/fish/conf.d/secrets.fish`.)
2. **Exclude runtime state & caches.** Never commit logs (`*.log`), sockets (`*.sock*`), caches (e.g. `fcitx5/conf/cached_layouts`), clipboard history (`noctalia`), or auto-downloaded plugin binaries (`herdr`, `herdr-app`). Dotter creates real target directories and symlinks only tracked files inside them.
3. **Add the config:**
   - Copy the clean config file(s) into `configs/<app>/`.
   - Add a `[<app>.files]` entry in `.dotter/global.toml` and attach `<app>` to the appropriate preset group (`terminals`, `cli`, `desktop`, `qt`, `agent-hooks`, or `windows`).
4. **Cut over safely:**
   - If the live target is an existing non-symlink file, back it up or verify `diff` is empty before removing the file and running `dotter deploy`.
   - If the live target is an old directory symlink, replace it with a real directory (preserving any untracked runtime files) before running `dotter deploy`.
5. **Verify:**
   - Run `dotter deploy --dry-run`, then `dotter deploy`, then a second `dotter deploy --dry-run` (should produce no pending changes).

## 4. Special cases

- **Neovim (`nvim`):** Managed in its own repository. Do not add it here.
- **Noctalia-generated files:** Keep auto-generated theme/color files (e.g. `~/.config/luciole/colors.toml`, `configs/sonora/themes/`) untracked so Noctalia can rewrite them without dirtying Git.
- **Reference-only configs:** `configs/mimeapps/mimeapps.list` is tracked for reference only; do not symlink it via Dotter.
- **Fish (`fish`):** Keep secrets (API keys, tokens) out of `configs/fish/config.fish`; store them in an untracked file such as `~/.config/fish/conf.d/secrets.fish` (`chmod 600`).
- **Windows (`noctty`):** Configured under `[windows]` / `[noctty]` in `.dotter/global.toml` (shares `shaders/` and `themes/` with `configs/ghostty`), with a WSL copy helper in `scripts/deploy-noctty-wsl.sh`.
- **Root-owned / external resources:** Use `scripts/install-system.sh`, `scripts/install-fonts.sh`, and `scripts/install-tmux-plugins.sh`. Copy upstream URLs verbatim; never guess or normalize them.
- **README screenshots (`img/README/`):** Convert screenshots to WebP instead of committing raw PNGs so they render on both GitHub and Codeberg without bloating `.git`; overwrite `img/README/preview.webp` via `magick <screenshot.png> -quality 85 img/README/preview.webp`.

## 5. Validation

Run the narrowest check for what changed, plus `dotter deploy --dry-run`:

```bash
dotter deploy --dry-run
bash -n scripts/*.sh
fish -n configs/fish/config.fish
kitty --debug-config
ghostty --check-config
foot --check-config
umbriel config validate
starship print-config
fastfetch --config configs/fastfetch/config.jsonc
```

## 6. Committing

Stage specific paths only (`git add <paths>`); never `git add -A` or `git add .` (the worktree may contain editor swap files or `.cache/`).

Conventional commit subjects:

```text
feat(<app>): ...
fix(<app>): ...
config(<app>): ...
docs: ...
chore: ...
```
