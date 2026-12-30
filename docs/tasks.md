# Tasks

A task is one file that names an agent, a worktree and a set of checks. The runner gives the agent the instruction, keeps going until the checks pass or the agent is blocked, and writes the state back after every step.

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
zhex run src/runner.zhex task.md
```

`status: next` is your go-ahead. The runner takes no other task, except one that an earlier run left at `building`.

`runner --llm` prints one page for another agent, and `runner --llm config`, `serve`, `json` and `files` print longer pages. Under `zhex run`, write `zhex run src/runner.zhex llm`. It needs no task or state and changes nothing.

## The task file

Fields come first, one `key: value` on each line between two `---` lines. Everything below them is the instruction, sent to the agent as it is.

| Field | Written by | Default | Meaning | Example |
| --- | --- | --- | --- | --- |
| id | you | none | For you; the runner does not use it. | empty-case |
| title | you | none | For you; the runner does not use it. | Test the empty case |
| status | both | required | next, building, review or blocked. | next |
| sources | runner | empty | Order of sources for this task. | luna, nexus |
| source | runner | empty | Source in use. | luna |
| worked | runner | empty | Sources that have worked on this task. | luna, nexus |
| quiet | runner | 0 | Turns in a row that ended with continue and changed nothing. | 2 |
| stuck | runner | empty | Sources of the order that made three such turns, and work no more on this task. | luna |
| priority | you | none | Lower numbers start first in many.zhex; tasks without one last. | 1 |
| agent | you | opencode | A known agent, or the whole command that starts one. | codex |
| model | you | empty | The model to use; empty lets the harness decide; zhex needs one. | openai/test-model |
| thinking | you | empty | Thinking level; empty lets the harness decide; zhex takes low, medium or high. | high |
| workdir | you | required | A folder in a linked git worktree; the agent works from its top folder. | /work/app-trees/ticket-1 |
| machine | you | empty | Host to run on, as ssh knows it; empty runs here. | workshop |
| permissions | you | refuse | How to answer permission requests: refuse or allow-once. | allow-once |
| max-cost | you | 1.00 for zhex, none for others | Most dollars over all runs; at the limit it stops with limit-reached. | 0.50 |
| max-plan | you | none | Whole percentage 1 to 100 of your plan; stops at limit-reached; codex is asked between turns only; not for zhex. | 80 |
| confine | you | on | off turns off the zhex sandbox; an error for other agents. | off |
| check-confine | you | on for zhex unless confine: off, else off | on runs checks under bwrap; off runs them as you. | on |
| check-writable | you | empty | Folders a confined check may write, separated by spaces; absolute or ~/. | /tmp/a ~/cache |
| check-network | you | on | off removes the network from a confined check. | off |
| timeout-ms | you | 1800000 | Limit for one turn, in milliseconds. | 600000 |
| check-timeout-ms | you | 1800000 | Limit for one check, in milliseconds. | 600000 |
| step-limit | you | 5 | Most turns in one run. | 10 |
| session | runner | empty | The agent's session, so the next run continues it. | scripted-1 |
| attempts | runner | 0 | Turns that ended normally, over all runs. | 2 |
| reason | runner | empty | Why the task is blocked. | step-limit reached |
| reply | runner | empty | Last 2,000 characters the agent said, as one quoted line. | "done" |
| checks | runner | empty | How each check went, with the end of a failed check's output. | "just test passed" |
| cost | runner | not reported | Dollars used over all runs, or not reported. | 0.25 |
| plan | runner | not reported | Last share of each plan window, or not reported. | 5h 5%, 7d 46% |
| session-cost | runner | empty | Last session cost the agent reported. | 0.12 |
| dirty | runner | empty | Worktree state the last builder turn left before checks. | " M source" |
| check-files | runner | empty | Untracked files checks made, with contents, left out of commits. | "new.txt:abc" |

A task has no `run-tokens` field and no turns field. A task's `zhex` agent gets 1000 turns, no token limit, and `max-cost` from the task (default `1.00`). The defaults in `harness.Settings` are 100 turns, 200,000 `run-tokens` and no cost limit (0). See [agents.md](agents.md) for limits and when they stop a turn.

The runner changes only its own lines and `status`. You can edit the file during a run: your changes are kept, and settings and instructions apply from the next run. A field the runner does not know is kept, with a note in case it is misspelled.

## How a run ends

| Status after | Exit | When |
| --- | --- | --- |
| `review` | 0 | Every check passed. Nothing is merged or pushed: review the branch. |
| `blocked` | 2 | The agent reported `blocked`, `step-limit` was reached, the task has no check, or a check is missing or cannot run. `reason` says which. |
| `building` | 1 | A turn failed, the agent could not start, stopped early, timed out or was cancelled, or a limit stopped it (`limit-reached` or `limit-unknown`). Run again to continue. |
| unchanged | 1 | The task was not `next` or `building`, a setting is wrong, another run holds the task, or a remote machine is not ready. |

To answer a blocked task, edit the instruction and set `status: next`. To stop a run after its current turn, change `status` to anything but `building`.

The agent is asked to end its reply with a line `done`, `blocked: <reason>` or `continue`. Only the last line counts.

- **Files the agent already changed stay changed**, however the run ends.
- **A turn can run past its limit, and how far depends on the agent.** The runner checks a cost or plan limit with every usage report and stops the turn there. OpenCode sends its one usage report at the end of a turn, so for OpenCode a limit works between turns only, and one turn can go far past it. Claude Code gives its plan about 1 s into a turn and its cost at the end, Pi its cost after every model reply. For Codex the plan is asked between turns only, so a plan limit can stop it between turns and one turn can go past it; Codex reports no cost, so a cost limit stops it with `limit-unknown` after its first turn. A cancelled agent gets up to 30 seconds to finish. The runner stops a silent agent after `timeout-ms` without output. For `zhex`, `max-cost` is checked before the next model call, so one model reply and the commands it asks for can run past it.

## Run several tasks

Put task files in one folder and run them together:

```bash
zhex run src/many.zhex tasks
zhex run src/many.zhex tasks 4
```

It takes the `*.md` task files in the folder whose status is `next` or `building`, and runs at most `jobs` at a time, two by default. Each task is one ordinary run of `runner.zhex` in its own process, so one failure does not stop the others. What a run prints, on both streams, goes to `<task>.log` beside the task file (`task.md.log` for `task.md`). The command is `zhex run src/runner.zhex`; set `RUNNER` to replace it, split on spaces, for a compiled runner.

Tasks start by `priority`, lowest number first, tasks without one last, then by file name. Two tasks with the same worktree never run at once, however the folder is spelled: the second waits, while the first waiting task whose worktree is free starts. Each task starts at most once in one call. A Markdown file that is not a task is named and skipped.

It prints a line when a task starts and when it ends, then a summary with each task's status and reason. A blocked task's reason comes from the task file; one that could not go on shows the last line of its log. The exit status is 0 when every task is in `review` or there is no task to run, 1 when some could not go on even if another is blocked, and 2 when some are blocked and none could not go on. Ctrl-C stops the running tasks and their agents and leaves them `building`, so the next call continues them.
