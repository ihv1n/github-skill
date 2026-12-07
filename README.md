# github-skill

One Markdown file that teaches any AI agent (Claude Code, OpenCode, Codex, Cursor) to read **and modify** a GitHub repo through the GitHub MCP server: branches, commits, pull requests, reviews, merges, issues. No `git`, no `gh`, no Python.

## Install

Download the ZIP (or `git clone https://github.com/ihv1n/github-skill`) and run the installer from the folder that holds `SKILL.md`:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1 -WhatIf   # dry run
```

It copies `SKILL.md` into every agent skill directory that already exists on the machine (`~/.claude/skills`, `~/.config/opencode/skills`, and the project's `.opencode/skills` when you vendored the folder inside a project), skips the ones that don't, then prints the `AGENTS.md` stub and the MCP server block for agents that don't use skill directories.

Agents that read a skill dir pick it up with no restart. Agents that read `AGENTS.md` / `CLAUDE.md` need the printed 4-line stub pasted in.

## Use

> "Fix the typo in README.md and open a PR."
> "Review PR #12."
> "Triage my open issues and label them."
> "Commit src/db.py with the connection fix on a new branch."

The agent creates a branch, commits, opens the PR, and reports the URL. It will not merge, close, or delete anything without asking you again.

## Rules it enforces

1. Never writes to the default branch — `create_branch` first, every time.
2. Reads a file's `sha` before updating it.
3. Asks before merging, closing, or any irreversible change.
4. Never writes secrets or `.env` content to a repo.
5. Shows branch + file list before pushing.

## Requirements

- A GitHub MCP server registered in your agent, with `GITHUB_PERSONAL_ACCESS_TOKEN` set to a PAT holding `repo` scope. `install.ps1` warns when the token is empty — an empty token still reads public repos but every write fails with 401.
- Nothing else.

## Limits (the skill says so instead of guessing)

No file or branch deletion, no branch listing, no PR close/retitle, no Actions logs, no releases, no tags, no settings. Those stay manual.

## Verify

Ask the agent to open a PR on one of your repos. A 401 means the token is bad or empty; a 409 means the file changed since it was read and the agent must re-read.
