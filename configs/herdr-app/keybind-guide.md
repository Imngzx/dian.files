# Herdr-app keybinding guide

This guide documents the current bindings in `keys.json`.

## Important difference from the TUI

Herdr-app does **not** support TUI-style prefix mode. `Ctrl+B` is not a prefix key and is left available to the terminal program.

The bindings below are the complete app-level shortcuts.

## Spaces

| Key | Action |
|---|---|
| `Alt+1..9` | Select tab 1–9 in the active space |
| `Alt+Shift+1..9` | Select space 1–9 |
| `Alt+Shift+Left` | Previous space |
| `Alt+Shift+Right` | Next space |
| `Ctrl+Shift+N` | Create a space |
| `Ctrl+Alt+Shift+D` | Close the current space |
| `Shift+F2` | Rename the current space |

## Tabs

| Key | Action |
|---|---|
| `Ctrl+PageUp` | Previous tab |
| `Ctrl+PageDown` | Next tab |
| `Ctrl+Shift+T` | Create a tab |
| `Ctrl+Shift+W` | Close the current tab |
| `F2` | Rename the current tab |

## Pane navigation and layout

| Key | Action |
|---|---|
| `Alt+H/J/K/L` | Move to the left/down/up/right pane |
| `Ctrl+Shift+O` | Split the pane to the right |
| `Ctrl+Shift+E` | Split the pane downward |
| `Ctrl+Shift+X` | Close the current pane |
| `Ctrl+Shift+Z` | Zoom the current pane |
| `Ctrl+Shift+B` | Toggle the sidebar |
| `Ctrl+Shift+L` | Switch layouts |

The active personal layout is `Jelly`.

## Agents and app controls

| Key | Action |
|---|---|
| `Alt+Up` | Previous agent |
| `Alt+Down` | Next agent |
| `Ctrl+Shift+K` | Open the picker |
| `Ctrl+Shift+P` | Open the command palette |
| `Ctrl+,` | Open settings |
| `Ctrl+Shift+/` | Open help |
| `Ctrl+=` | Zoom in |
| `Ctrl+-` | Zoom out |
| `Ctrl+0` | Reset zoom |

## Terminal bindings

These bindings apply when a terminal has focus.

| Key | Action |
|---|---|
| `Ctrl+Backspace` | Send `Ctrl+W` to the terminal program |
| `Ctrl+Left` | Send `Alt+B` to the terminal program |
| `Ctrl+Right` | Send `Alt+F` to the terminal program |
| `Ctrl+Shift+C` | Copy terminal selection |
| `Ctrl+Shift+V` | Paste into the terminal |
| `Ctrl+V` | Paste an image into the terminal |

Unbound keys continue to the terminal program. This preserves normal program controls such as `Ctrl+C`, `Ctrl+D`, and `Ctrl+Z`.

## Source of truth

Edit `keys.json` for persistent changes. Herdr-app reloads valid key changes live. Invalid bindings are reported in the app status/errors view.
