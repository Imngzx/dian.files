# dotfiles (Dotter)

Declarative symlink-based dotfiles managed with [Dotter](https://github.com/SuperCuber/dotter).

## Layout

- `.dotter/global.toml` — packages, preset groups (`all`, `terminals`, `cli`, `desktop`, `qt`), and symlink targets
- `.dotter/local.toml` — machine-local package selection (gitignored; copy from `.dotter/local.toml.example`)
- `configs/` — user-space configs deployed by Dotter
- `system/` — root-owned system configs (`keyd`)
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

## Fonts & System Scripts

- `./scripts/install-fonts.sh all` — installs `maple-mono`, `google-sans-flex`, and `pingfang`
- `./scripts/setup-chaotic-aur.sh` — idempotently enables Chaotic-AUR on Arch (with HTTPS key fallback if HKP is blocked)
- `./scripts/install-system.sh all` — installs `keyd`, `fcitx5` packages, and `pingfang`
- `./scripts/install-tmux-plugins.sh` — clones/updates tmux plugins (`tpm`, `tmux-which-key`, `tmux-resurrect`, `tmux-continuum`)

## Windows (`noctty`)

- **Native Windows Dotter:** set `packages = ["windows"]` in `.dotter/local.toml` (deploys to `~/AppData/Local/noctty`, sharing `shaders/` and `themes/` with `configs/ghostty`).
- **From WSL:** run `./scripts/deploy-noctty-wsl.sh` (copies dereferenced files into `%LOCALAPPDATA%\noctty`).
