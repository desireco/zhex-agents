# zhex-agents

A runner that steers coding agents, written in [Zhex](https://github.com/desireco/zhex).
You write a task file. The runner starts an agent, gives it the task, and keeps going until your own checks pass or the agent is blocked. It writes what happened back to the file after every step.

You need Zhex, git, and an agent that speaks the [Agent Client Protocol](https://agentclientprotocol.com). The default is `opencode acp`, signed in.

## Run a task

Give the agent a linked worktree, never your main checkout:

```bash
git worktree add ../empty-case -b empty-case
```

Write `task.md`:

```markdown
---
id: empty-case
title: Test the empty case
status: next
workdir: /full/path/to/empty-case
---

Add a test for the empty list to the parser tests, and fix what it finds.

## Done when

- just check
- just test
```

```bash
zhex run runner.zhex task.md
```

`status: next` is your go-ahead. The runner takes no other task, except one that an earlier run left at `building`.

## The task file

Fields come first, one `key: value` on each line between two `---` lines. Everything below them is the instruction, sent to the agent as it is.

| Field | Written by | Default | Meaning |
| --- | --- | --- | --- |
| `id`, `title`, `priority` | you | none | For you. The runner does not use them. |
| `status` | both | required | See below. |
| `agent` | you | `opencode acp` | The command that starts the agent, split on spaces. |
| `workdir` | you | required | A folder in a linked git worktree. The agent works from the worktree's top folder. |
| `permissions` | you | `refuse` | How to answer a permission request: `refuse` or `allow-once`. |
| `timeout-ms` | you | 1800000 | The limit for one turn: 30 minutes. |
| `check-timeout-ms` | you | 1800000 | The limit for one check: 30 minutes. |
| `step-limit` | you | 5 | The most turns in one run. |
| `session` | runner | empty | The agent's session, so the next run continues it. |
| `attempts` | runner | 0 | Turns that ended normally, over all runs. |
| `reason` | runner | empty | Why the task is blocked. |
| `reply` | runner | empty | The last 2,000 characters the agent said, as one quoted line. |
| `checks` | runner | empty | How each check went the last time, with the end of the output of one that failed. |

The runner changes only its own lines and `status`. You can edit the file during a run: your changes are kept, and settings and instructions apply from the next run. A field the runner does not know is kept, with a note in case it is misspelled.

## The checks

List the commands that decide whether the task is done under `## Done when`, one `- ` item each. When the agent reports `done`, the runner runs them in the worktree, in order.

- **All pass:** the task goes to `review`.
- **One fails or runs too long:** the rest are skipped. The agent gets the task again with the command, its exit status and the end of its output, and that uses up a step.
- **One cannot run at all**, because no such program exists: the task is `blocked`, since the task file is what needs fixing.

A task needs at least one check; without any it is `blocked` before the agent starts. Commands are split on spaces and run without a shell, so pipes and quotes do not work. Put those in a script.

The agent can edit anything in the worktree, including the scripts and tests your checks run. Look for that when you review.

## How a run ends

| Status after | Exit | When |
| --- | --- | --- |
| `review` | 0 | Every check passed. Nothing is merged or pushed: review the branch. |
| `blocked` | 2 | The agent reported `blocked`, `step-limit` was reached, or a check is missing or cannot run. `reason` says which. |
| `building` | 1 | A turn failed: the agent could not start, stopped early, timed out or was cancelled. Run again to continue. |
| unchanged | 1 | The task was not `next` or `building`, a setting is wrong, or another run has the task. |

To answer a blocked task, edit the instruction and set `status: next`. To stop a run after its current turn, change `status` to anything but `building`.

The agent is asked to end its reply with a line `done`, `blocked: <reason>` or `continue`. Only the last line counts.

- **Files the agent already changed stay changed**, however the run ends.
- **A turn can run a little past its limit.** The runner checks the limit when the agent sends something, and stops a silent agent after `timeout-ms` without output. A cancelled agent gets up to 30 seconds to finish.

## What this does not protect

This is not a sandbox. The agent runs as you, and its own settings decide what it does without asking. OpenCode, for example, writes files in the worktree without a permission request. `permissions` only answers the requests the agent chooses to send.

## The code

- `runner.zhex` — the command.
- `loop.zhex` — the claim, the turns and the report.
- `checks.zhex` — the done-conditions.
- `task.zhex` — reading and changing the task file.
- `turn.zhex` — one turn with an agent.

## Tests

The tests use a scripted agent, so they need no network and no account. They do need git and `mktemp`.

```bash
zhex test .
```

If `zhex` is not on your PATH, name it: `ZHEX=/path/to/zhex /path/to/zhex test .`
