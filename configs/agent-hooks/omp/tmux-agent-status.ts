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
  pi.on("agent_start", () => {
    runHook("tmux-agent-working.sh");
  });

  pi.on("agent_end", () => {
    runHook("tmux-agent-done.sh");
  });
}
