---
name: bento-terminal-orchestration
description: Organize authorized coding agents and log observers in a shared remote terminal using tmux, Zellij, or Screen. Use when the task explicitly needs multiple interactive panes.
---

# Bento Terminal Orchestration

Check the terminal multiplexer, available memory and CPU, and where the user expects sessions to run.
Reuse an existing session when safe.
Reserve panes for the coordinator, bounded workers, and logs.
Use interactive panes for tools that need a TTY.
Keep each writer in its own worktree or scope.
Label panes by task, record the session name, and leave resumable commands.
Before integrating, inspect each diff and verify the combined change through the project CI.
Close only panes created for the task when their work is done.
