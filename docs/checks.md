# Checks

List the commands that decide whether the task is done under `## Done when`, one `- ` item each. When the agent reports `done`, the runner runs them in the worktree, in order.

- **All pass:** the task goes to `review`.
- **One fails or runs too long:** the rest are skipped. The agent gets the task again with the command, its exit status and the end of its output, and that uses up a step.
- **One cannot run at all**, because no such program exists: the task is `blocked`, since the task file is what needs fixing.

A task needs at least one check; without any it is `blocked` before the agent starts. Commands are split on spaces and run without a shell, so pipes and quotes do not work. Put those in a script.

The ticket agent takes checks only from `## Done when` in the project file. A list like that in a ticket is part of its text and runs nothing.

## Confinement

Checks run as you unless they are confined. A confined check runs under `bwrap` in the worktree. It may write in the worktree, in its own temporary folder mounted at `/tmp` that lasts for the run, and in the folders named by `check-writable`. The rest of the disk is read-only, the hidden paths listed for the harness are hidden, and the worktree's `.git` stays read-only, so a check that needs git to write gets a clear failure from git.

`check-network: off` takes the network away; `127.0.0.1` still works inside because bwrap brings loopback up. `GOCACHE` points under `/tmp` unless `~/.cache/go-build` is named in `check-writable`, when it points there. Caches such as `~/.cache/go-build` and `~/go` are read-only unless named.

`check-confine` defaults to `on` when `agent` is `zhex` and `confine` is not `off`, and to `off` for every other agent. Only the `zhex` agent is confined by default. OpenCode, Codex, Claude Code and Pi are not confined by the runner, and their checks are not confined unless `check-confine: on`. Codex's own sandbox ends where the checks begin. When a check is to be confined and `bwrap` is missing, the task is not claimed and the error says to install bubblewrap or set `check-confine: off`.

The `checks` summary in the task file has one line for each check that ran; a confined check is marked `(confined)`.

The agent can edit anything in the worktree, including the scripts and tests your checks run. Look for that when you review.
