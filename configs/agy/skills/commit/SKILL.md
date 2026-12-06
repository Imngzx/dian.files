---
name: commit
description: >-
  Inspect changes, stage relevant files selectively, and create focused,
  conventional git commits. Use when the user runs /commit or asks to commit
  changes.
---

# Commit Workflow

1. Run `git status` and `git diff` (plus `git diff --cached` if anything is already staged) to inspect all changes.
2. Check recent commit style with `git log -n 5 --oneline` so the message matches the repo's conventions.
3. Group changes into separate, focused logical units before staging:
   - **Never bundle multiple unrelated or distinct changes into a single commit.**
   - Split changes by logical unit (e.g., per feature, bug fix, app/config, or refactor) so each commit is atomic and self-contained.
   - Only combine changes when they are tightly coupled and cannot stand on their own, or when the user explicitly asks for a single commit.
4. For each logical unit, stage only its files (`git add <file1> <file2> ...`) and commit them separately:
   - Never run `git add -A` or `git add .` — leave unrelated modified/untracked files untouched.
   - Never commit secrets, credentials, or lockfile churn unrelated to the task unless asked.
   - Write a concise Conventional Commits message (`feat(scope): ...`, `fix(scope): ...`, `config(scope): ...`, `refactor(scope): ...`, `chore(scope): ...`, `docs(scope): ...`) focusing on *why*, and run `git commit -m "..."`.
5. Never push to a remote unless explicitly asked.
6. Run `git log -n <count> --stat` and `git status -s` to confirm the commit(s) succeeded and show what remains unstaged.
