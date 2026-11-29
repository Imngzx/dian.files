# dotfiles (Dotter)

Declarative symlink-based dotfiles managed with [Dotter](https://github.com/SuperCuber/dotter).

## Layout

- `.dotter/global.toml` — packages, preset groups (`all`, `terminals`, `cli`, `desktop`, `qt`), and symlink targets
- `.dotter/local.toml` — machine-local package selection (gitignored; copy from `.dotter/local.toml.example`)
- `configs/` — user-space configs deployed by Dotter
- `system/` — root-owned system configs (`keyd`, `fcitx5-themes`)
- `scripts/` — helpers for system configs and tmux plugins

## Usage

1. Install Dotter (e.g. `paru -S dotter` or `cargo install dotter`).
2. Preview changes first:
   ```bash
   dotter deploy --dry-run
   ```
3. Deploy symlinks:
   ```bash
   dotter deploy
   ```
   *(If existing files or old `JellyDotFiles` symlinks conflict, inspect them first or pass `--force` only after verifying backups.)*

> **Note when migrating from `JellyDotFiles` directory symlinks:**
> Dotter creates real directories and symlinks individual files inside them (preventing runtime logs/caches from polluting git). Before running `dotter deploy` on `herdr`, `herdr-app`, or `noctalia`, replace the old directory symlink with a real directory (preserving any runtime state/plugins you want to keep from `/home/alice/JellyDotFiles/items/<name>/src`).

## Intentionally excluded

- **Neovim (`nvim`)** — managed in its own repository.
- **Fish (`fish`)** — omitted for now because live `config.fish` contains AI API keys. Move secrets to an untracked file (e.g. `~/.config/fish/conf.d/secrets.fish`) before adding `fish` to this repo.
- **Inactive items** — `fuzzel`, `niri`, `xdg-desktop-portal`, and local font items not currently present on this machine.
