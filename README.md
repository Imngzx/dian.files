<div align="center">

# dian.files

Declarative symlink-based dotfiles.

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&logo=arch-linux&logoColor=white)](https://archlinux.org/)
[![NixOS](https://img.shields.io/badge/NixOS-5277C3?style=for-the-badge&logo=nixos&logoColor=white)](https://nixos.org/)
![Windows / WSL](https://img.shields.io/badge/Windows_%2F_WSL-0078D6?style=for-the-badge&logo=windows&logoColor=white)
[![Dotter](https://img.shields.io/badge/Managed_with-Dotter-CE422B?style=for-the-badge&logo=rust&logoColor=white)](https://github.com/SuperCuber/dotter)
[![Neovim](https://img.shields.io/badge/Neovim-stellar--vim-57A143?style=for-the-badge&logo=neovim&logoColor=white)](https://github.com/Imngzx/stellar-vim)

![Desktop preview](img/README/aemeath.webp)

</div>

---

## Overview

Packages and preset groups are defined in [`.dotter/global.toml`](.dotter/global.toml):

| Group | Included packages |
| :--- | :--- |
| **`terminals`** | `foot`, `ghostty`, `kitty`, `rex`, `tmux` |
| **`cli`** | `agy`, `agy-hooks`, `fastfetch`, `fish`, `git`, `lazygit`, `mpv`, `omp-hooks`, `starship`, `yazi` |
| **`desktop`** | `fcitx5`, `fcitx5-themes`, `kdeglobals`, `luciole`, `mangohud`, `noctalia`, `opentabletdriver`, `sonora`, `umbriel` *(opt-in standalone: `dolphin`, `herdr`, `herdr-app`)* |
| **`qt`** | `qt5ct`, `qt6ct` |
| **`agent-hooks`** | `agy-hooks`, `omp-hooks`, `claude-hooks`, `codex-hooks` *(the latter two are opt-in)* |
| **`windows`** | `ahk`, `noctty`, `rex-windows` |

## Repository Layout

| Path | Description |
| :--- | :--- |
| [`.dotter/global.toml`](.dotter/global.toml) | Tracked package definitions, preset groups, and symlink targets |
| [`.dotter/local.toml.example`](.dotter/local.toml.example) | Template for machine-local package selection (copy to gitignored `.dotter/local.toml`) |
| [`configs/`](configs/) | User-space application configs deployed via Dotter symlinks |
| [`system/`](system/) | Root-owned system configs (`keyd`, `systemd-resolved`, `intel-undervolt` — native Linux Intel only) |
| [`scripts/`](scripts/) | Setup & helper scripts for Dotter, fonts, system configs, plugins, and WSL sync |

## Quick Start

### 1. Install Dotter

- **Linux / WSL / macOS (Apple Silicon):**

  ```bash
  ./scripts/install-dotter.sh
  ```

  Downloads the official prebuilt binary to `~/.local/bin/dotter` (no Rust toolchain needed).

- **Package managers:**
  - **Arch:** `paru -S dotter-rs-bin`
  - **macOS / Linuxbrew:** `brew install dotter`
  - **Windows:** `scoop install dotter` or `winget install -e --id SuperCuber.Dotter`
  - **Cargo:** `cargo install dotter`

### 2. Choose machine-local packages

```bash
cp .dotter/local.toml.example .dotter/local.toml
```

- **Linux (default):** `packages = ["all"]` — deploys `terminals`, `cli`, `desktop`, `qt` (includes `agy-hooks` and `omp-hooks`; add `claude-hooks` / `codex-hooks` if needed)
- **Windows:** `packages = ["windows"]` — deploys `ahk`, `noctty`, and `rex-windows`
- **Custom subset:** list any mix of groups or individual packages (e.g. `packages = ["terminals", "cli"]`)

### 3. Preview and deploy

```bash
dotter deploy --dry-run
dotter deploy
```

> [!TIP]
> Always inspect `dotter deploy --dry-run` before deploying. If existing files conflict, diff or back them up before passing `--force`.

<details>
<summary>Migrating from old <code>JellyDotFiles</code> directory symlinks</summary>

Dotter creates real target directories and symlinks individual tracked files inside them so runtime logs and caches never pollute Git. Before running `dotter deploy` on `herdr`, `herdr-app`, or `noctalia`, replace the old directory symlink with a real directory (preserving any runtime state or plugins you want to keep from `~/JellyDotFiles/items/<name>/src`).

</details>

## Scripts & System Setup

| Script | Purpose |
| :--- | :--- |
| [`./scripts/install-dotter.sh`](scripts/install-dotter.sh) | Installs the prebuilt `dotter` binary into `~/.local/bin/dotter` (Linux x64/arm64, WSL, macOS arm64) |
| [`./scripts/install-fonts.sh all`](scripts/install-fonts.sh) | Installs `maple-mono`, `google-sans-flex`, and `pingfang` |
| [`./scripts/setup-chaotic-aur.sh`](scripts/setup-chaotic-aur.sh) | Idempotently enables Chaotic-AUR on Arch (with HTTPS key fallback if HKP is blocked) |
| [`./scripts/setup-cloudflare-dns.sh`](scripts/setup-cloudflare-dns.sh) | Configures `systemd-resolved` with Cloudflare DNS-over-TLS (`1.1.1.1`) |
| [`./scripts/install-system.sh all`](scripts/install-system.sh) | Runs `chaotic-aur`, `cloudflare-dns`, `keyd`, `intel-undervolt` (native Linux Intel only), `fcitx5` packages, and `pingfang` |
| [`./scripts/install-tmux-plugins.sh`](scripts/install-tmux-plugins.sh) | Clones/updates tmux plugins (`tpm`, `tmux-which-key`, `tmux-resurrect`, `tmux-continuum`) |
| [`./scripts/install-agy-plugins.sh`](scripts/install-agy-plugins.sh) | Installs/updates Antigravity CLI (`agy`) plugins (`github`, `sonarqube`, `pdf`) and mirrors the root GitHub MCP manifest |

## Windows & WSL (`ahk`, `noctty`, `rex-windows`)

- **Native Windows Dotter** (`packages = ["windows"]` in `.dotter/local.toml`):
  - **`ahk`** — deploys `keyd-windows.ahk` as a regular file (`type = "template"`) to `~/Documents/KeydWindows/keyd-windows.ahk`
  - **`noctty`** — deploys to `~/AppData/Local/noctty` (sharing `shaders/` and `themes/` with [`configs/ghostty`](configs/ghostty))
  - **`rex-windows`** — deploys `init.lua` and `themes/noctalia` to `~/AppData/Roaming/rex`
- **From WSL:**
  - [`./scripts/deploy-noctty-wsl.sh`](scripts/deploy-noctty-wsl.sh) — copies dereferenced Noctty config, shaders, and themes into `%LOCALAPPDATA%\noctty`
  - [`./scripts/deploy-rex-wsl.sh`](scripts/deploy-rex-wsl.sh) — copies `init.lua` and `themes/noctalia` into `%APPDATA%\rex` and imports the theme into Rex (see [`configs/rex/windows-wsl.md`](configs/rex/windows-wsl.md) for Windows + WSL 2 notes)

## Intentionally Excluded

- **Neovim (`nvim`)** — maintained in its own repository: [Imngzx/stellar-vim](https://github.com/Imngzx/stellar-vim).
- **Reference-only configs** — [`configs/mimeapps/mimeapps.list`](configs/mimeapps/mimeapps.list) is tracked for reference and not symlinked by Dotter.
- **Inactive items** — `fuzzel`, `niri`, `xdg-desktop-portal`, and local font items not currently present on this machine.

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
