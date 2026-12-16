-- Rex keybindings ported from configs/tmux/tmux.conf
-- Pure keybindings only (no tmux plugins, Python, or shell scripts).

local prefix = "ctrl+b"
local function lead(key)
  return prefix .. ">" .. key
end

-- Prefix passthrough (press Ctrl+B twice to send literal Ctrl+B)
rex.bind(lead("ctrl+b"), "pane.send_key", { key = "ctrl+b" })

-- Keep Ctrl+D (shell EOF), Ctrl+K (shell kill-line), and Ctrl+N free
rex.unbind("ctrl+d")
rex.unbind("ctrl+k")
rex.unbind("ctrl+n")

-- Reload config
rex.bind(lead("shift+r"), "client.config.reload")

-- Native Rex switchers (replaces tmux-goto.py, choose-tree, and tmux-next-agent.sh)
rex.bind(lead("g"), "pane.go_to")
rex.bind(lead("w"), "session.switch")
rex.bind(lead("a"), "pane.view_activity")

-- Tabs (tmux windows)
rex.bind(lead("c"), "client.tab.new")
rex.bind(lead("shift+t"), "client.tab.rename")
rex.bind(lead("shift+x"), "client.tab.close")
rex.bind(lead("p"), "client.tab.previous")
rex.bind(lead("n"), "client.tab.next")

for i = 1, 9 do
  rex.bind("alt+" .. i, "client.tab.goto", { index = i })
end

-- Panes: splits, close, zoom
rex.bind(lead("v"), "pane.split", { direction = "right" })
rex.bind(lead("s"), "pane.split", { direction = "down" })
rex.bind(lead("x"), "pane.close")
rex.bind(lead("z"), "pane.zoom")

-- Panes: focus (prefix + hjkl, prefix + Tab/Ctrl+Tab, Alt + hjkl/Arrows)
rex.bind(lead("h"), "pane.focus.left")
rex.bind(lead("j"), "pane.focus.down")
rex.bind(lead("k"), "pane.focus.up")
rex.bind(lead("l"), "pane.focus.right")

rex.bind(lead("tab"), "pane.focus_next")
rex.bind(lead("ctrl+tab"), "pane.focus_previous")

rex.bind("alt+h", "pane.focus.left")
rex.bind("alt+j", "pane.focus.down")
rex.bind("alt+k", "pane.focus.up")
rex.bind("alt+l", "pane.focus.right")

rex.bind("alt+left", "pane.focus.left")
rex.bind("alt+down", "pane.focus.down")
rex.bind("alt+up", "pane.focus.up")
rex.bind("alt+right", "pane.focus.right")

-- Panes: single-step resize (prefix + Shift-H/J/K/L)
rex.bind(lead("shift+h"), "pane.resize", { direction = "left" })
rex.bind(lead("shift+j"), "pane.resize", { direction = "down" })
rex.bind(lead("shift+k"), "pane.resize", { direction = "up" })
rex.bind(lead("shift+l"), "pane.resize", { direction = "right" })

-- Panes: repeatable resize mode (prefix + r, then hjkl or arrows; Esc to exit)
rex.bind(lead("r"), "client.mode.enter", { name = "resize" })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Copy mode (prefix + y)
rex.bind(lead("y"), "pane.copy_mode.enter")

-- ============================================================================
-- Linux client (reserved for upcoming native Linux Rex client)
-- Deployed to ~/.config/rex/init.lua via Dotter ([rex] in [terminals]).
-- ============================================================================
-- Add Linux-specific client settings, theme, or keybind overrides here once
-- the native Linux client is released.

