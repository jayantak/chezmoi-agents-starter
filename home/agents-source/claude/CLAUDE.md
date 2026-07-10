# Claude Code Overlay

Cross-agent rules live in `~/AGENTS.md` (symlinked to `agents-source/AGENTS.md`).
Keep this file Claude-specific so Claude sessions don't pay for duplicated global
context. This is an example overlay — edit it for your own workflow.

## Skills routing

For any parallel-agent work — fan-out, spawning workers, multi-PR review/fix,
batch-over-many-items — prefer the `dispatch` skill. It coordinates worker
agents and degrades gracefully from herdr to a portable git-worktree backend.

## Model usage

Suggest a model switch only when it changes the outcome — a heavier model for
architecture, subtle debugging, or security review; a lighter one for reads,
renames, and mechanical work. Otherwise stay on your default.
