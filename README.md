# zhex-agents

A runner that steers coding agents, written in [Zhex](https://github.com/desireco/zhex).
It takes one turn at a time: read a task file, start the agent, wait for its turn to end, and record how it went. The next run resumes the same session.

You need Zhex, git, and an agent that speaks the [Agent Client Protocol](https://agentclientprotocol.com). The default is `opencode acp`, signed in.

## Run a turn

Give the agent a linked worktree, never your main checkout:

```bash
git worktree add ../my-task -b my-task
```

Write `task.json`:

```json
{
  "instruction": "Add a test for the empty case.",
  "workdir": "/full/path/to/my-task"
}
```

```bash
zhex run runner.zhex task.json
```

Continue the same session with a new instruction:

```bash
zhex run runner.zhex task.json "Now fix the failing test."
```

## The task file

| Field | Default | Meaning |
| --- | --- | --- |
| `instruction` | none, required | What to tell the agent. A second argument replaces it. |
| `workdir` | none, required | A folder in a linked git worktree. The agent works from the worktree's top folder. |
| `agent` | `["opencode", "acp"]` | The command that starts the agent. |
| `permissions` | `"refuse"` | How to answer a permission request: `"refuse"` or `"allow-once"`. |
| `timeout-ms` | 1800000 | The limit for one turn: 30 minutes. |
| `session`, `attempts`, `ended`, `reply` | empty | Written by the runner. `reply` keeps the last 2,000 characters. |

A misspelled field is an error.

## When a turn fails

The runner prints the reason, exits with status 1, and leaves the task file as it was. This covers an agent that cannot start, exits early or refuses, a timeout, and Ctrl-C.

- **Files the agent already changed stay changed.** Look at the worktree before you run again.
- **The agent may remember the failed turn.** If the task already had a session, the next run resumes it, failed turn included.
- **A turn can run a little past its limit.** The limit starts with the instruction. The runner checks it when the agent sends something, and a silent agent is stopped after `timeout-ms` without output. A cancelled agent gets up to 30 seconds to finish.

## What this does not protect

This is not a sandbox. The agent runs as you, and its own settings decide what it does without asking. OpenCode, for example, writes files in the worktree without a permission request. `permissions` only answers the requests the agent chooses to send.

## Tests

The tests use a scripted agent, so they need no network and no account. They do need git and `mktemp`.

```bash
zhex test .
```

If `zhex` is not on your PATH, name it: `ZHEX=/path/to/zhex /path/to/zhex test .`
