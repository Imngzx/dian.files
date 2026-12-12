# dotfiles (Dotter)

Declarative symlink-based dotfiles managed with [Dotter](https://github.com/SuperCuber/dotter).

![](img/README/2026-11-30-09-02-37.png)

## Layout

- `.dotter/global.toml` — packages, preset groups (`all`, `terminals`, `cli`, `desktop`, `qt`, `agent-hooks`, `windows`), and symlink targets
- `.dotter/local.toml` — machine-local package selection (gitignored; copy from `.dotter/local.toml.example`)
- `configs/` — user-space configs deployed by Dotter
- `system/` — root-owned system configs (`keyd`, `systemd-resolved`, `intel-undervolt` — native Linux Intel only)
- `scripts/` — helpers for system configs, tmux plugins, and `agy` plugins

## Usage

1. Install Dotter:

   - **Linux / WSL / macOS (Apple Silicon):** `./scripts/install-dotter.sh` (downloads the official prebuilt binary to `~/.local/bin/dotter`, no Rust needed)
   - **Package managers:** `paru -S dotter-rs-bin` (Arch), `brew install dotter` (macOS/Linuxbrew), `scoop install dotter` or `winget install -e --id SuperCuber.Dotter` (Windows), or `cargo install dotter`

2. Create `.dotter/local.toml` from the example and choose what to deploy:

   ```bash
   cp .dotter/local.toml.example .dotter/local.toml
   ```

   - **Linux:** `packages = ["all"]` (deploys `terminals`, `cli`, `desktop`, `qt`, including `agy-hooks` and `omp-hooks`; add `claude-hooks` / `codex-hooks` if needed)
   - **Windows:** `packages = ["windows"]` (Windows-specific only: `ahk` and `noctty`)
   - **Subset:** list any individual packages or groups (e.g. `packages = ["terminals", "cli"]`)

3. Preview changes first:

   ```bash
   dotter deploy --dry-run
   ```

4. Deploy symlinks:

   ```bash
   dotter deploy
   ```

   *(If existing files or old `JellyDotFiles` symlinks conflict, inspect them first or pass `--force` only after verifying backups.)*

> **Note when migrating from `JellyDotFiles` directory symlinks:**
> Dotter creates real directories and symlinks individual files inside them (preventing runtime logs/caches from polluting git). Before running `dotter deploy` on `herdr`, `herdr-app`, or `noctalia`, replace the old directory symlink with a real directory (preserving any runtime state/plugins you want to keep from `~/JellyDotFiles/items/<name>/src`).

## Intentionally excluded

- **Neovim (`nvim`)** — managed in its own [repository](https://github.com/Imngzx/stellar-vim).
- **Inactive items** — `fuzzel`, `niri`, `xdg-desktop-portal`, and local font items not currently present on this machine.

## Fonts & System Scripts

- `./scripts/install-dotter.sh` — downloads the official prebuilt `dotter` binary into `~/.local/bin/dotter` (Linux x64/arm64, WSL, macOS arm64)
- `./scripts/install-fonts.sh all` — installs `maple-mono`, `google-sans-flex`, and `pingfang`
- `./scripts/setup-chaotic-aur.sh` — idempotently enables Chaotic-AUR on Arch (with HTTPS key fallback if HKP is blocked)
- `./scripts/setup-cloudflare-dns.sh` — configures `systemd-resolved` with Cloudflare DNS-over-TLS (`1.1.1.1`)
- `./scripts/install-system.sh all` — installs `chaotic-aur`, `cloudflare-dns`, `keyd`, `intel-undervolt` (native Linux Intel only), `fcitx5` packages, and `pingfang`
- `./scripts/install-tmux-plugins.sh` — clones/updates tmux plugins (`tpm`, `tmux-which-key`, `tmux-resurrect`, `tmux-continuum`)
- `./scripts/install-agy-plugins.sh` — installs/updates Antigravity CLI (`agy`) plugins (`github`, `sonarqube`, `pdf`) and configures the root GitHub MCP manifest

## Windows (`ahk`, `noctty`)

- **Native Windows Dotter:** set `packages = ["windows"]` in `.dotter/local.toml`:
  - `ahk` deploys `keyd-windows.ahk` as a regular file (`type = "template"`) to `~/Documents/KeydWindows/keyd-windows.ahk`
  - `noctty` deploys to `~/AppData/Local/noctty` (sharing `shaders/` and `themes/` with `configs/ghostty`)
- **From WSL:** run `./scripts/deploy-noctty-wsl.sh` (copies dereferenced files into `%LOCALAPPDATA%\noctty`).

## Dual Remote (GitHub + Codeberg)

To configure a fresh clone to push to both GitHub and Codeberg and fetch from both (`git fetch --all`):

```bash
git remote set-url --add --push origin https://github.com/Imngzx/dian.files.git
git remote set-url --add --push origin https://codeberg.org/JellyCat/dian.files.git
git remote add codeberg https://codeberg.org/JellyCat/dian.files.git
```

Because `~/.gitconfig` auto-switches to Codeberg identity when a `codeberg.org` remote is present, pin GitHub locally if you prefer green **Verified** commits on GitHub (see [`configs/git/gpg.md`](configs/git/gpg.md) to toggle):

```bash
git config --local user.name "Imngzx"
git config --local user.email "117638365+Imngzx@users.noreply.github.com"
```
