#!/usr/bin/env python3
"""Herdr-style floating 'Go to' session & window switcher for tmux."""

from __future__ import annotations

import os
import select
import signal
import subprocess
import sys
import termios
import time
import tty
import unicodedata
from dataclasses import dataclass, field

AGENT_CMDS = {"agy", "omp", "claude", "grok", "codex"}
EDITOR_CMDS = {"nvim", "vim", "vi", "nano", "hx", "helix", "micro", "emacs"}
GIT_CMDS = {"lazygit", "tig", "gitui"}
SHELL_CMDS = {"zsh", "bash", "fish", "sh", "dash", "nu", "elvish", "csh", "tcsh", "ksh"}

SPINNER_FRAMES = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"
BRAILLE_SPINNERS = set("⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏⣾⣽⣻⢿⡿⣟⣯⣷")
CANCEL_HINTS = (
    "esc to cancel",
    "esc to interrupt",
    "esc to stop",
    "ctrl+c to cancel",
    "ctrl+c to interrupt",
)

FILTER_KEYS = {
    "a": "agent",
    "e": "editor",
    "g": "git",
    "t": "terminal",
}


@dataclass(slots=True)
class WindowInfo:
    session_id: str
    window_id: str
    index: str
    name: str
    active: bool
    bell: bool
    panes: int
    command: str
    path: str
    category: str
    detail: str
    pane_title: str = ""
    working: bool = False
    done: bool = False


@dataclass(slots=True)
class SessionInfo:
    session_id: str
    name: str
    attached: bool
    path: str
    windows: list[WindowInfo] = field(default_factory=list)


@dataclass(slots=True)
class Row:
    kind: str  # "session" or "window"
    session: SessionInfo
    window: WindowInfo | None = None
    is_last_child: bool = False


def run_tmux(args: list[str]) -> str:
    try:
        proc = subprocess.run(
            ["tmux", *args],
            capture_output=True,
            text=True,
            check=False,
        )
        return proc.stdout
    except OSError:
        return ""


def hex_to_ansi(hex_color: str, bg: bool = False) -> str:
    h = hex_color.strip().lstrip("#")
    if len(h) != 6:
        return ""
    try:
        r = int(h[0:2], 16)
        g = int(h[2:4], 16)
        b = int(h[4:6], 16)
    except ValueError:
        return ""
    code = 48 if bg else 38
    return f"\033[{code};2;{r};{g};{b}m"


def load_palette() -> dict[str, str]:
    tokens = [
        "@noctalia_primary",
        "@noctalia_on_primary",
        "@noctalia_on_surface",
        "@noctalia_on_surface_variant",
        "@noctalia_outline",
        "@noctalia_outline_variant",
        "@noctalia_tertiary_container",
    ]
    fmt = "\t".join(f"#{{{t}}}" for t in tokens)
    out = run_tmux(["display-message", "-p", fmt]).rstrip("\n")
    parts = out.split("\t") if out else []
    raw = {t: (parts[i] if i < len(parts) else "") for i, t in enumerate(tokens)}

    primary_fg = hex_to_ansi(raw["@noctalia_primary"], bg=False)
    on_surface_fg = hex_to_ansi(raw["@noctalia_on_surface"], bg=False)
    outline_fg = hex_to_ansi(raw["@noctalia_outline"], bg=False)

    return {
        "primary_fg": primary_fg or "\033[36m",
        "primary_bg": hex_to_ansi(raw["@noctalia_primary"], bg=True) or "\033[46m",
        "on_primary_fg": hex_to_ansi(raw["@noctalia_on_primary"], bg=False)
        or "\033[30m",
        "text_fg": on_surface_fg or "\033[37m",
        "subtext_fg": hex_to_ansi(raw["@noctalia_on_surface_variant"], bg=False)
        or on_surface_fg
        or "\033[37m",
        "muted_fg": outline_fg or "\033[90m",
        "rule_fg": hex_to_ansi(raw["@noctalia_outline_variant"], bg=False)
        or outline_fg
        or "\033[90m",
        "accent_fg": hex_to_ansi(raw["@noctalia_tertiary_container"], bg=False)
        or primary_fg
        or "\033[35m",
        "reset": "\033[0m",
        "default_bg": "\033[49m",
        "bold": "\033[1m",
    }


def classify_window(command: str, window_name: str) -> tuple[str, str]:
    cmd = command.strip()
    wname = window_name.strip()
    if cmd in AGENT_CMDS:
        return ("agent", cmd)
    if wname in AGENT_CMDS:
        return ("agent", wname)
    if cmd in EDITOR_CMDS:
        return ("editor", cmd)
    if cmd in GIT_CMDS:
        return ("git", cmd)
    if cmd == "ssh":
        return ("ssh", "ssh")
    if cmd in SHELL_CMDS or not cmd:
        return ("terminal", "shell")
    return ("terminal", cmd)


def lines_indicate_working(lines: list[str]) -> bool:
    tail = [line.strip() for line in lines if line.strip()][-6:]
    for line in tail:
        if not BRAILLE_SPINNERS.isdisjoint(line):
            return True
        low = line.lower()
        if any(hint in low for hint in CANCEL_HINTS):
            return True
    return False


def batch_capture_panes(window_ids: list[str]) -> dict[str, list[str]]:
    if not window_ids:
        return {}
    sentinel = "__TMUX_GOTO_CAP__\x1f"
    cmd: list[str] = []
    for idx, wid in enumerate(window_ids):
        if idx > 0:
            cmd.append(";")
        cmd.extend(
            [
                "display-message",
                "-p",
                f"{sentinel}{wid}",
                ";",
                "capture-pane",
                "-p",
                "-t",
                wid,
            ]
        )
    out = run_tmux(cmd)
    captures: dict[str, list[str]] = {}
    cur_wid: str | None = None
    for line in out.splitlines():
        if line.startswith(sentinel):
            cur_wid = line[len(sentinel) :]
            captures[cur_wid] = []
        elif cur_wid is not None:
            captures[cur_wid].append(line)
    return captures


def load_tmux_state(
    prev_working: set[str] | None = None,
) -> tuple[list[SessionInfo], str, str, str]:
    raw = run_tmux(
        [
            "display-message",
            "-p",
            "C\t#{session_id}\t#{window_id}\t#{client_tty}",
            ";",
            "list-sessions",
            "-F",
            "S\t#{session_id}\t#{session_name}\t#{session_attached}\t#{session_path}",
            ";",
            "list-windows",
            "-a",
            "-F",
            "W\t#{session_id}\t#{window_id}\t#{window_index}\t#{window_name}\t#{window_active}\t#{window_bell_flag}\t#{window_panes}\t#{pane_current_command}\t#{pane_current_path}\t#{pane_title}\t#{@agent_done}\t#{@agent_working}",
        ]
    )

    cur_session = ""
    cur_window = ""
    client_tty = ""
    sessions_by_id: dict[str, SessionInfo] = {}
    session_order: list[SessionInfo] = []
    raw_windows: list[tuple[list[str], SessionInfo, str, str]] = []
    capture_needed: list[str] = []

    for line in raw.splitlines():
        parts = line.split("\t")
        if not parts:
            continue
        tag = parts[0]
        if tag == "C":
            cur_session = parts[1] if len(parts) > 1 else ""
            cur_window = parts[2] if len(parts) > 2 else ""
            client_tty = parts[3] if len(parts) > 3 else ""
        elif tag == "S" and len(parts) >= 5:
            sid, sname, attached, spath = parts[1], parts[2], parts[3] != "0", parts[4]
            s = SessionInfo(session_id=sid, name=sname, attached=attached, path=spath)
            sessions_by_id[sid] = s
            session_order.append(s)
        elif tag == "W" and len(parts) >= 10:
            sid = parts[1]
            sess = sessions_by_id.get(sid)
            if not sess:
                continue
            wid = parts[2]
            wname = parts[4]
            cmd = parts[8]
            wtitle = parts[10] if len(parts) > 10 else ""
            cat, detail = classify_window(cmd, wname)
            if cat == "agent" and BRAILLE_SPINNERS.isdisjoint(wtitle):
                capture_needed.append(wid)
            raw_windows.append((parts, sess, cat, detail))

    captures = batch_capture_panes(capture_needed)
    option_updates: list[str] = []

    for parts, sess, cat, detail in raw_windows:
        sid, wid, widx, wname, wactive, wbell, wpanes, cmd, wpath = parts[1:10]
        wtitle = parts[10] if len(parts) > 10 else ""
        wdone_opt = parts[11] if len(parts) > 11 else ""
        wworking_opt = parts[12] if len(parts) > 12 else ""
        try:
            panes_n = int(wpanes)
        except ValueError:
            panes_n = 1
        is_current = sid == cur_session and wid == cur_window
        bell = wbell == "1"

        working = False
        if cat == "agent":
            if not BRAILLE_SPINNERS.isdisjoint(wtitle):
                working = True
            else:
                working = lines_indicate_working(captures.get(wid, []))

        done = False
        if cat == "agent":
            was_working = (
                prev_working is not None and wid in prev_working
            ) or wworking_opt == "1"
            if working:
                if wworking_opt != "1":
                    if option_updates:
                        option_updates.append(";")
                    option_updates.extend(
                        ["set-window-option", "-q", "-t", wid, "@agent_working", "1"]
                    )
                if wdone_opt == "1":
                    if option_updates:
                        option_updates.append(";")
                    option_updates.extend(
                        ["set-window-option", "-qu", "-t", wid, "@agent_done"]
                    )
            else:
                if wworking_opt == "1":
                    if option_updates:
                        option_updates.append(";")
                    option_updates.extend(
                        ["set-window-option", "-qu", "-t", wid, "@agent_working"]
                    )
                if not is_current:
                    if was_working:
                        if option_updates:
                            option_updates.append(";")
                        option_updates.extend(
                            ["set-window-option", "-q", "-t", wid, "@agent_done", "1"]
                        )
                        done = True
                    elif bell or wdone_opt == "1":
                        done = True

        win = WindowInfo(
            session_id=sid,
            window_id=wid,
            index=widx,
            name=wname,
            active=(wactive == "1"),
            bell=bell,
            panes=panes_n,
            command=cmd,
            path=wpath,
            category=cat,
            detail=detail,
            pane_title=wtitle,
            working=working,
            done=done,
        )
        sess.windows.append(win)
        if win.active and wpath:
            sess.path = wpath

    if option_updates:
        run_tmux(option_updates)

    for s in session_order:
        if not s.path and s.windows:
            s.path = s.windows[0].path

    return session_order, cur_session, cur_window, client_tty


def display_width(text: str) -> int:
    if text.isascii():
        return len(text)
    w = 0
    for ch in text:
        if unicodedata.combining(ch):
            continue
        eaw = unicodedata.east_asian_width(ch)
        w += 2 if eaw in ("W", "F") else 1
    return w


def truncate_text(text: str, max_w: int) -> str:
    if max_w <= 0:
        return ""
    if text.isascii():
        if len(text) <= max_w:
            return text
        return "…" if max_w == 1 else f"{text[: max_w - 1]}…"
    if display_width(text) <= max_w:
        return text
    if max_w == 1:
        return "…"
    out: list[str] = []
    cur = 0
    for ch in text:
        cw = (
            0
            if unicodedata.combining(ch)
            else (2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1)
        )
        if cur + cw > max_w - 1:
            break
        out.append(ch)
        cur += cw
    out.append("…")
    return "".join(out)


def pad_right(text: str, width: int) -> str:
    t = truncate_text(text, width)
    rem = width - display_width(t)
    return t + (" " * max(0, rem))


def build_rows(
    sessions: list[SessionInfo],
    query: str,
    category_filter: str | None,
) -> tuple[list[Row], int, int]:
    tokens = [tok for tok in query.lower().split() if tok]
    rows: list[Row] = []
    total_windows = sum(len(s.windows) for s in sessions)
    shown_windows = 0

    for s in sessions:
        sess_hay = f"{s.name} {s.path}".lower()
        sess_matches_query = all(tok in sess_hay for tok in tokens) if tokens else True

        matched_wins: list[WindowInfo] = []
        for w in s.windows:
            if category_filter and w.category != category_filter:
                continue
            if tokens and not sess_matches_query:
                win_hay = f"{s.name} {w.name} {w.index} {w.category} {w.detail} {w.command} {w.path}".lower()
                if not all(tok in win_hay for tok in tokens):
                    continue
            matched_wins.append(w)

        if category_filter and not matched_wins:
            continue
        if tokens and not sess_matches_query and not matched_wins:
            continue

        rows.append(Row(kind="session", session=s))
        for idx, w in enumerate(matched_wins):
            rows.append(
                Row(
                    kind="window",
                    session=s,
                    window=w,
                    is_last_child=(idx == len(matched_wins) - 1),
                )
            )
        shown_windows += len(matched_wins)

    return rows, shown_windows, total_windows


def read_key(fd: int) -> str:
    b = os.read(fd, 1)
    if not b:
        return ""
    if b == b"\x1b":
        # Check if an escape sequence follows
        r, _, _ = select.select([fd], [], [], 0.025)
        if not r:
            return "ESC"
        seq = bytearray(b)
        while True:
            r, _, _ = select.select([fd], [], [], 0.008)
            if not r:
                break
            ch = os.read(fd, 1)
            if not ch:
                break
            seq.extend(ch)
            if len(seq) >= 2 and seq[1] in (ord("["), ord("O")):
                last = seq[-1]
                if 0x40 <= last <= 0x7E and len(seq) >= 3:
                    break
            else:
                break
        s = seq.decode("utf-8", errors="ignore")
        if s in ("\x1b[A", "\x1bOA"):
            return "UP"
        if s in ("\x1b[B", "\x1bOB"):
            return "DOWN"
        if s in ("\x1b[C", "\x1bOC"):
            return "RIGHT"
        if s in ("\x1b[D", "\x1bOD"):
            return "LEFT"
        if s in ("\x1b[5~",):
            return "PGUP"
        if s in ("\x1b[6~",):
            return "PGDN"
        if s in ("\x1b[H", "\x1bOH", "\x1b[1~"):
            return "HOME"
        if s in ("\x1b[F", "\x1bOF", "\x1b[4~"):
            return "END"
        if s in (
            "\x1b[127;5u",
            "\x1b[27;5;127~",
            "\x1b[8;5u",
            "\x1b[27;5;8~",
            "\x1b\x7f",
        ):
            return "CTRL_BS"
        return "UNKNOWN"

    # Decode multi-byte UTF-8 if needed
    first = b[0]
    if first < 0x80:
        if first in (10, 13):
            return "ENTER"
        if first in (127, 8):
            return "BS"
        if first == 3:
            return "CTRL_C"
        if first == 14:
            return "DOWN"
        if first == 16:
            return "UP"
        if first == 21:
            return "CTRL_U"
        if first == 23:
            return "CTRL_BS"
        if first == 9:
            return "TAB"
        return b.decode("ascii", errors="ignore")

    buf = bytearray(b)
    need = 0
    if (first & 0xE0) == 0xC0:
        need = 1
    elif (first & 0xF0) == 0xE0:
        need = 2
    elif (first & 0xF8) == 0xF0:
        need = 3
    for _ in range(need):
        r, _, _ = select.select([fd], [], [], 0.01)
        if not r:
            break
        buf.extend(os.read(fd, 1))
    return buf.decode("utf-8", errors="ignore")


def render(
    pal: dict[str, str],
    rows: list[Row],
    selected: int,
    scroll: int,
    query: str,
    search_mode: bool,
    category_filter: str | None,
    shown_windows: int,
    total_windows: int,
    cur_session: str,
    cur_window: str,
    spinner_idx: int = 0,
    last_frame: str = "",
) -> tuple[int, int, str]:
    cols, lines = os.get_terminal_size()
    pad_x = 1 if cols >= 20 else 0
    inner_w = max(10, cols - pad_x * 2)
    margin = " " * pad_x

    # Vertical budget:
    # 0: search bar
    # 1: divider
    # 2: blank
    # 3 .. lines-4: list area
    # lines-3: selected path
    # lines-2: blank
    # lines-1: help bar
    list_top = 3
    footer_lines = 3
    list_height = max(1, lines - list_top - footer_lines)

    if selected < scroll:
        scroll = selected
    elif selected >= scroll + list_height:
        scroll = selected - list_height + 1
    scroll = max(0, min(scroll, max(0, len(rows) - list_height)))

    out: list[str] = ["\033[H"]
    rst = pal["reset"] + pal["default_bg"]

    def put_line(row_idx: int, content: str) -> None:
        out.append(f"\033[{row_idx + 1};1H\033[2K{content}{rst}")

    # Row 0: Search bar + count
    if category_filter:
        count_label = f"{category_filter} · {shown_windows}/{total_windows} terminals"
    elif query:
        count_label = f"{shown_windows}/{total_windows} terminals"
    else:
        noun = "terminal" if total_windows == 1 else "terminals"
        count_label = f"{total_windows} {noun}"

    count_w = display_width(count_label)
    left_max = max(4, inner_w - count_w - 2)

    if search_mode:
        q_shown = truncate_text(query, max(1, left_max - 3))
        left_plain_w = 2 + display_width(q_shown) + 1
        left_rendered = (
            f"{pal['primary_fg']}/{pal['text_fg']} {q_shown}{pal['primary_fg']}▌{rst}"
        )
    elif query:
        q_shown = truncate_text(query, max(1, left_max - 2))
        left_plain_w = 2 + display_width(q_shown)
        left_rendered = f"{pal['primary_fg']}/{pal['text_fg']} {q_shown}{rst}"
    else:
        placeholder = truncate_text("/ search agents and terminals", left_max)
        left_plain_w = display_width(placeholder)
        left_rendered = f"{pal['muted_fg']}{placeholder}{rst}"

    gap = max(1, inner_w - left_plain_w - count_w)
    top_line = f"{margin}{left_rendered}{' ' * gap}{pal['muted_fg']}{count_label}"
    put_line(0, top_line)

    # Row 1: Divider
    put_line(1, f"{margin}{pal['rule_fg']}{'─' * inner_w}")

    # Row 2: Blank spacer
    put_line(2, "")

    # Rows 3..list_top+list_height-1: Tree rows
    if not rows:
        msg = "No matching sessions or terminals"
        msg_t = truncate_text(msg, inner_w)
        put_line(list_top, f"{margin}{pal['muted_fg']}{msg_t}")
        for i in range(1, list_height):
            put_line(list_top + i, "")
    else:
        cat_col_w = 10
        det_col_w = 10
        right_block_w = cat_col_w + 1 + det_col_w if inner_w >= 44 else 0

        for i in range(list_height):
            idx = scroll + i
            screen_y = list_top + i
            if idx >= len(rows):
                put_line(screen_y, "")
                continue

            row = rows[idx]
            is_sel = idx == selected

            if row.kind == "session":
                text = pad_right(row.session.name, inner_w)
                if is_sel:
                    line = f"{margin}{pal['primary_bg']}{pal['on_primary_fg']}{pal['bold']}{text}"
                else:
                    line = f"{margin}{pal['default_bg']}{pal['text_fg']}{pal['bold']}{text}"
                put_line(screen_y, line)
            else:
                w = row.window
                assert w is not None
                branch = "└─ " if row.is_last_child else "├─ "
                is_cur_win = w.session_id == cur_session and w.window_id == cur_window
                if w.working:
                    marker = SPINNER_FRAMES[spinner_idx % len(SPINNER_FRAMES)]
                elif w.done:
                    marker = "✓"
                elif w.bell:
                    marker = "●"
                elif is_cur_win or w.active:
                    marker = "◆"
                else:
                    marker = " "

                suffix = f" · {w.index}" if (w.panes > 1 or is_cur_win) else ""
                name_part = f" · {w.name}{suffix}"

                if right_block_w > 0:
                    left_budget = max(8, inner_w - right_block_w - 2)
                    prefix_w = display_width(branch) + display_width(marker)
                    name_trunc = truncate_text(
                        name_part, max(1, left_budget - prefix_w)
                    )
                    left_w = prefix_w + display_width(name_trunc)

                    cat_str = pad_right(w.category, cat_col_w)
                    if w.working:
                        det_label = "working"
                    elif w.done:
                        det_label = "done"
                    else:
                        det_label = w.detail
                    det_str = pad_right(det_label, det_col_w)
                    right_str = f"{cat_str} {det_str}"
                    mid_gap = " " * max(1, inner_w - left_w - display_width(right_str))

                    if is_sel:
                        line = (
                            f"{margin}{pal['primary_bg']}{pal['on_primary_fg']}"
                            f"{branch}{marker}{name_trunc}{mid_gap}{right_str}"
                        )
                    else:
                        marker_color = (
                            pal["primary_fg"]
                            if (w.working or w.done or w.bell or is_cur_win)
                            else pal["text_fg"]
                        )
                        det_color = (
                            pal["primary_fg"]
                            if (w.working or w.done)
                            else pal["muted_fg"]
                        )
                        line = (
                            f"{margin}{pal['default_bg']}"
                            f"{pal['rule_fg']}{branch}"
                            f"{marker_color}{marker}"
                            f"{pal['text_fg']}{name_trunc}"
                            f"{mid_gap}"
                            f"{pal['muted_fg']}{cat_str} {det_color}{det_str}"
                        )
                else:
                    full_left = pad_right(f"{branch}{marker}{name_part}", inner_w)
                    if is_sel:
                        line = f"{margin}{pal['primary_bg']}{pal['on_primary_fg']}{full_left}"
                    else:
                        line = f"{margin}{pal['default_bg']}{pal['text_fg']}{full_left}"

                put_line(screen_y, line)

    # Footer: path, blank, hints
    path_y = lines - 3
    blank_y = lines - 2
    hint_y = lines - 1

    sel_path = ""
    if rows and 0 <= selected < len(rows):
        sel_row = rows[selected]
        sel_path = sel_row.window.path if sel_row.window else sel_row.session.path

    if path_y >= list_top:
        put_line(
            path_y, f"{margin}{pal['subtext_fg']}{truncate_text(sel_path, inner_w)}"
        )
    if blank_y >= list_top:
        put_line(blank_y, "")
    if hint_y >= list_top:
        if search_mode:
            hints = "type to filter · ↑↓ select · enter open · esc done"
        else:
            hints = "↑↓/j/k rows · ←→ workspace · / search · a/e/g/t filter · enter open · esc close"
        put_line(hint_y, f"{margin}{pal['muted_fg']}{truncate_text(hints, inner_w)}")

    frame = "".join(out)
    if frame != last_frame:
        sys.stdout.write(frame)
        sys.stdout.flush()
    return scroll, list_height, frame


def jump_workspace(rows: list[Row], selected: int, direction: int) -> int:
    session_indices = [i for i, r in enumerate(rows) if r.kind == "session"]
    if not session_indices:
        return selected
    if direction > 0:
        for idx in session_indices:
            if idx > selected:
                return idx
        return session_indices[0]
    else:
        for idx in reversed(session_indices):
            if idx < selected:
                return idx
        return session_indices[-1]


def activate_row(row: Row, client_tty: str) -> None:
    cmd: list[str] = []
    if row.window is not None:
        cmd.extend(
            ["set-window-option", "-t", row.window.window_id, "-qu", "@agent_done", ";"]
        )
        cmd.extend(["select-window", "-t", row.window.window_id, ";"])
    else:
        for w in row.session.windows:
            if w.active:
                cmd.extend(
                    ["set-window-option", "-t", w.window_id, "-qu", "@agent_done", ";"]
                )
                break
    cmd.append("switch-client")
    if client_tty:
        cmd.extend(["-c", client_tty])
    cmd.extend(["-t", row.session.session_id])
    run_tmux(cmd)


def main() -> int:
    if not sys.stdin.isatty() or not sys.stdout.isatty():
        return 0

    pal = load_palette()
    sessions, cur_session, cur_window, client_tty = load_tmux_state()
    if not sessions:
        return 0

    query = ""
    search_mode = False
    category_filter: str | None = None

    rows, shown_w, total_w = build_rows(sessions, query, category_filter)
    has_working = any(row.window and row.window.working for row in rows)

    # Pre-select the current session header (or active window)
    selected = 0
    for i, r in enumerate(rows):
        if r.kind == "session" and r.session.session_id == cur_session:
            selected = i
            break
    scroll = 0
    last_frame = ""

    fd = sys.stdin.fileno()
    old_tty = termios.tcgetattr(fd)
    sig_r, sig_w = os.pipe()
    os.set_blocking(sig_r, False)
    os.set_blocking(sig_w, False)
    old_wakeup = signal.set_wakeup_fd(sig_w, warn_on_full_buffer=False)

    def on_winch(_signum: int, _frame: object) -> None:
        pass

    signal.signal(signal.SIGWINCH, on_winch)

    try:
        tty.setraw(fd)
        sys.stdout.write("\033[?1049h\033[?25l\033[2J")
        sys.stdout.flush()

        spinner_idx = 0
        last_tick = time.monotonic()
        last_refresh = last_tick

        while True:
            scroll, list_height, last_frame = render(
                pal=pal,
                rows=rows,
                selected=selected,
                scroll=scroll,
                query=query,
                search_mode=search_mode,
                category_filter=category_filter,
                shown_windows=shown_w,
                total_windows=total_w,
                cur_session=cur_session,
                cur_window=cur_window,
                spinner_idx=spinner_idx,
                last_frame=last_frame,
            )

            # Wait for input, resize, spinner tick, or periodic state refresh
            key = ""
            need_redraw = False
            while True:
                now_mono = time.monotonic()
                next_refresh = max(0.0, 0.6 - (now_mono - last_refresh))
                if has_working:
                    next_tick = max(0.0, 0.09 - (now_mono - last_tick))
                    timeout = min(next_refresh, next_tick)
                else:
                    timeout = next_refresh

                r, _, _ = select.select([fd, sig_r], [], [], timeout)
                if sig_r in r:
                    try:
                        os.read(sig_r, 64)
                    except OSError:
                        pass
                    last_frame = ""
                    need_redraw = True
                    break
                if fd in r:
                    key = read_key(fd)
                    break

                now_mono = time.monotonic()
                if now_mono - last_refresh >= 0.6:
                    last_refresh = now_mono
                    prev_working = {
                        w.window_id for s in sessions for w in s.windows if w.working
                    }
                    prev_key = None
                    if rows and 0 <= selected < len(rows):
                        sr = rows[selected]
                        prev_key = (
                            sr.kind,
                            sr.session.session_id,
                            sr.window.window_id if sr.window else "",
                        )
                    sessions, cur_session, cur_window, client_tty = load_tmux_state(
                        prev_working=prev_working
                    )
                    rows, shown_w, total_w = build_rows(
                        sessions, query, category_filter
                    )
                    has_working = any(row.window and row.window.working for row in rows)
                    if prev_key and rows:
                        for i, row in enumerate(rows):
                            rk = (
                                row.kind,
                                row.session.session_id,
                                row.window.window_id if row.window else "",
                            )
                            if rk == prev_key:
                                selected = i
                                break
                        else:
                            selected = min(selected, len(rows) - 1)
                    else:
                        selected = 0
                    need_redraw = True
                    break

                if has_working and (now_mono - last_tick >= 0.09):
                    last_tick = now_mono
                    spinner_idx = (spinner_idx + 1) % len(SPINNER_FRAMES)
                    need_redraw = True
                    break

            if need_redraw or not key:
                continue

            if key == "CTRL_C":
                return 0

            if search_mode:
                if key == "ESC":
                    search_mode = False
                elif key == "ENTER" and rows and 0 <= selected < len(rows):
                    activate_row(rows[selected], client_tty)
                    return 0
                elif key == "UP" and rows:
                    selected = (selected - 1) % len(rows)
                elif key == "DOWN" and rows:
                    selected = (selected + 1) % len(rows)
                elif key == "BS" and query:
                    query = query[:-1]
                    rows, shown_w, total_w = build_rows(
                        sessions, query, category_filter
                    )
                    has_working = any(row.window and row.window.working for row in rows)
                    selected = min(selected, max(0, len(rows) - 1))
                elif key == "CTRL_BS" and query:
                    q = query.rstrip()
                    sp = q.rfind(" ")
                    query = "" if sp == -1 else q[: sp + 1]
                    rows, shown_w, total_w = build_rows(
                        sessions, query, category_filter
                    )
                    has_working = any(row.window and row.window.working for row in rows)
                    selected = min(selected, max(0, len(rows) - 1))
                elif key == "CTRL_U" and query:
                    query = ""
                    rows, shown_w, total_w = build_rows(
                        sessions, query, category_filter
                    )
                    has_working = any(row.window and row.window.working for row in rows)
                    selected = min(selected, max(0, len(rows) - 1))
                elif len(key) == 1 and key.isprintable():
                    query += key
                    rows, shown_w, total_w = build_rows(
                        sessions, query, category_filter
                    )
                    has_working = any(row.window and row.window.working for row in rows)
                    selected = 0
                continue

            # Normal navigation mode
            if key in ("ESC", "q"):
                if key == "ESC" and (query or category_filter):
                    query = ""
                    category_filter = None
                    rows, shown_w, total_w = build_rows(
                        sessions, query, category_filter
                    )
                    has_working = any(row.window and row.window.working for row in rows)
                    selected = 0
                    continue
                return 0
            elif key in ("j", "DOWN") and rows:
                selected = (selected + 1) % len(rows)
            elif key in ("k", "UP") and rows:
                selected = (selected - 1) % len(rows)
            elif key == "PGDN" and rows:
                selected = min(len(rows) - 1, selected + max(1, list_height - 1))
            elif key == "PGUP" and rows:
                selected = max(0, selected - max(1, list_height - 1))
            elif key in ("RIGHT", "l") and rows:
                selected = jump_workspace(rows, selected, +1)
            elif key in ("LEFT", "h") and rows:
                selected = jump_workspace(rows, selected, -1)
            elif key == "HOME":
                selected = 0
            elif key == "END" and rows:
                selected = len(rows) - 1
            elif key == "/":
                search_mode = True
            elif key in FILTER_KEYS:
                target_cat = FILTER_KEYS[key]
                category_filter = None if category_filter == target_cat else target_cat
                rows, shown_w, total_w = build_rows(sessions, query, category_filter)
                has_working = any(row.window and row.window.working for row in rows)
                selected = 0
            elif key == "0" and (category_filter or query):
                category_filter = None
                query = ""
                rows, shown_w, total_w = build_rows(sessions, query, category_filter)
                has_working = any(row.window and row.window.working for row in rows)
                selected = 0
            elif key == "ENTER" and rows and 0 <= selected < len(rows):
                activate_row(rows[selected], client_tty)
                return 0
    finally:
        signal.set_wakeup_fd(old_wakeup)
        os.close(sig_r)
        os.close(sig_w)
        termios.tcsetattr(fd, termios.TCSADRAIN, old_tty)
        sys.stdout.write("\033[?25h\033[0m\033[?1049l")
        sys.stdout.flush()


if __name__ == "__main__":
    raise SystemExit(main())
