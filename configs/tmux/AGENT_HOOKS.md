# Agent Hooks for tmux

These hooks drive the three-state agent indicator in the tmux tab bar and cross-platform desktop notifications with sound:

- **Working (`@agent_working`)**: animated Braille spinner (`⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏`)
- **Done (`@agent_done`)**: `✓` + desktop notification & sound (when the tab is in the background, session is detached, or terminal window is unfocused)
- **Focused / Idle**: `󰚩` (automatically clears `@agent_done` on window switch, session switch, or terminal focus-in)

Scripts:

- Start hook: `~/.config/tmux/sh/tmux-agent-working.sh`
- Done hook: `~/.config/tmux/sh/tmux-agent-done.sh`

Optional environment overrides:

- `TMUX_AGENT_NOTIFY=0` — disable desktop notifications & sound
- `TMUX_AGENT_SOUND=/path/to/sound.oga` (or macOS sound name like `Glass`, or `none`)

---

## `agy` (Antigravity CLI)

File: `~/.gemini/config/hooks.json`

```json
{
  "tmux-agent-status": {
    "PreInvocation": [
      {
        "type": "command",
        "command": "~/.config/tmux/sh/tmux-agent-working.sh",
        "timeout": 5
      }
    ],
    "Stop": [
      {
        "type": "command",
        "command": "~/.config/tmux/sh/tmux-agent-done.sh",
        "timeout": 5
      }
    ]
  }
}
```

---

## `omp` (oh-my-pi)

File: `~/.omp/agent/extensions/tmux-agent-status.ts`

```ts
import { spawn } from "node:child_process";
import { homedir } from "node:os";
import { join } from "node:path";

const SH_DIR = join(homedir(), ".config", "tmux", "sh");

function runHook(script: string): void {
  try {
    const child = spawn(join(SH_DIR, script), [], {
      stdio: "ignore",
      detached: true,
    });
    child.on("error", () => {});
    child.unref();
  } catch {
    // Ignore if script is unavailable
  }
}

export default function tmuxAgentStatus(pi: {
  on: (event: string, handler: (...args: unknown[]) => void) => void;
}): void {
  // Do nothing inside Herdr panes (Herdr handles agent state via OSC 7501).
  if (process.env.HERDR_PANE_ID || process.env.HERDR_WORKSPACE_ID || process.env.HERDR_ENV) {
    return;
  }

  pi.on("agent_start", () => {
    runHook("tmux-agent-working.sh");
  });

  pi.on("agent_end", () => {
    runHook("tmux-agent-done.sh");
  });
}
```

---

## `claude` (Claude Code)

File: `~/.claude/settings.json`

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.config/tmux/sh/tmux-agent-working.sh"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.config/tmux/sh/tmux-agent-done.sh"
          }
        ]
      }
    ]
  }
}
```

---

## `codex` (OpenAI Codex CLI)

File: `~/.codex/config.toml`

```toml
notify = ["bash", "-lc", "~/.config/tmux/sh/tmux-agent-done.sh"]
```
