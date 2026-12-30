# Agents

Every agent except `zhex` is driven over the [Agent Client Protocol](https://agentclientprotocol.com). OpenCode speaks it itself. The others go through an adapter that `npx` downloads at a fixed version the first time, so they need Node.

| `agent:` | Checked on 2026-12-24 |
| --- | --- |
| `opencode` | Works: turns, resuming, timeouts, permissions. |
| `codex` | Works: turns, resuming, timeouts, permissions. |
| `claude` | Works: turns, resuming, timeouts, permissions. |
| `pi` | Works: turns, resuming, timeouts. **It never asks for permission.** |
| `zhex` | Built in. Works: bash, edits, transcript edits, limits, confinement. |

Any other agent that speaks the protocol works by its command, for example `agent: my-agent --acp`. That includes one you write in Zhex with `std/acp`.

## Models and thinking

A task's `model` and `thinking` choose the model and thinking level for that agent only, never for the harness's own settings. Empty lets the harness decide.

Each time a session is opened or continued, the model is set first and then the thinking level, each found by its config option category (`model` or `thought_level`), not by its id. A value is matched as offered, without regard to case, or as the end of exactly one offered value after a `/`. If several match, the run fails and names them. An unknown value fails with `model-unknown` or `thinking-unknown` and up to five close offered values; an agent that offers no such option fails with `not-offered`.

A wrong value stops the run before the first instruction, and the task file is left as it was, status included, so you can correct it and run it again. Each run's log has one line on stderr saying which model and thinking level are in use, including the harness's own; an option the agent does not offer and nobody asked for is left out.

A task keeps its session with the agent that started it. To hand it to another agent, clear `session` as well.

## Permissions

The task's `permissions` becomes the `answer` word passed to the executor. With `permissions: refuse`, it picks the choice whose kind is `reject_once`, so an agent that asks to do something outside its rules is told no. OpenCode ends its turn at a refusal: the runner tells it what was refused and lets it go on another way, and the third refusal in a run makes the task `blocked`, with what it wanted in `reason`. With `allow-once`, it picks `allow_once`, so every request is granted, one at a time.

- **OpenCode** is started so that it asks before touching files outside the worktree. Its own scratch folder, `/tmp/opencode`, is allowed. It does not ask for shell commands that write elsewhere in a way it cannot see.
- **Codex** is started with its own sandbox, which allows writing in the worktree and in temporary folders, and asks for the rest. A git commit in a linked worktree writes to the main repository, so Codex needs `allow-once` to commit.
- **Pi** never asks. `refuse` does not hold it back: it wrote a file outside the worktree. The runner says so when it starts.
- **Claude Code** is started in its "accept edits" mode. It edits files in the worktree and runs simple shell commands there without asking, and asks for the rest: a write outside the worktree, `python3`, `git add` and `git commit` were all refused under `refuse`. The runner still runs the checks, but give it `allow-once` when it has to run programs itself. In its own "auto" mode it decides by itself, and wrote outside the worktree without asking.

## The zhex agent

`agent: zhex` runs the harness in `harness.zhex`. It needs `model`. Its `thinking` is `low`, `medium` or `high` and is sent to the service as `"reasoning": {"effort": "<level>"}`; empty leaves it out. It calls OpenRouter at `https://openrouter.ai/api/v1` with `OPENROUTER_API_KEY`. Its sessions are folders under `~/.zhex-agents/zhex-sessions`; the task's `session` field holds the folder path. A session folder has `context/transcript.json`, `outputs/`, `tmp/`, `last-good.json` and `meter.json`. Only `context/` and `tmp/` are writable by commands; `outputs/` is readable, and `last-good.json` and `meter.json` are not writable.

Where Zhex is installed, its prompt says to write scripts in Zhex and not in Python, Perl, awk or sed, and to change files with `zhex-edit`; `zhex-show` is named when it is there. `install.sh` installs these. A short guide to the language lies in the session's folder as `context/zhex.md`: the model reads it before its first program, so the prompt stays short. Both are in `scripting.zhex`, and a test runs every program of the guide. Without Zhex the prompt says nothing of it.

It has one tool, `bash`, with `command` and `timeout_s` (120 by default, at most 3600). A result has the output, then `[exit N, T s]` or `[killed after T s]`. Bad arguments are answered to the model as an error, and nothing runs. Output over 20,000 characters keeps its beginning and end; the whole output is in `outputs/`, and the result names the file.

After each turn one line is added with the turn, the size of the conversation in tokens, tokens and cost so far, and minutes. Cost is kept in whole billionths of a dollar; a cost that cannot be read or does not fit is zero. The transcript is written after every turn, whole. The model may edit `context/transcript.json`; if it changed during a command, its version is sent next. If the edit is not valid or the service refuses it, the last good transcript comes back and the model is told in one line. On opening a session whose last tool call has no result, `[no result: the program stopped]` is added. Ctrl-C ends the turn, whether a command or the model is at work, and leaves the session ready to continue.

It ends when the model answers without a tool call. `harness.Settings` defaults are 100 `turns`, 200,000 `run-tokens` and `max-cost` 0 (0 means no limit), with `sessions`, `confine`, `writable`, `hidden` and `keep-env`. A task's `zhex` agent uses 1000 turns, no token limit (`run-tokens: 0`) and the task's `max-cost`, which defaults to `1.00`. A limit fails with `limit-reached`, and the session can be continued with a higher one. An empty `sessions` uses the endpoint setup's folder, or `~/.zhex-agents/zhex-sessions` when that is empty.

Commands are confined by default with `bwrap`. A command can write only in the worktree, `context/` and `tmp/`. `writable` adds folders. `hidden` adds folders or files a command cannot read; by default these are the places below your home where logins and keys are kept (`~/.zhex-agents/.env`, ssh and gpg, git's saved passwords, `.netrc`, GitHub, the clouds and Docker, the coding agents, password stores and browsers; the whole list is in `sandbox.zhex`), and any `.env` in the folder the program was started in, when they exist. `/run` is a fresh temporary folder, with only the system resolver bound back. The key's variable, socket variables, and every variable whose name has `KEY`, `TOKEN`, `SECRET`, `PASSWORD` or `CREDENTIAL` are removed from the command's environment, confined or not; `keep-env` names secret-named variables to pass anyway. `XDG_CACHE_HOME` and `GOCACHE` point under `/tmp`. Without `bwrap` the harness refuses to start with `not-confined`, unless `confine` is false or the task says `confine: off`. The `.git` of a linked worktree is outside the worktree and stays read-only, so the model cannot commit; the prompt says so.

The confinement is not a full boundary. A command can use the network and can read any file that is not hidden. Checks under `## Done when` run confined by default as well; see [checks.md](checks.md). Set `check-confine: off` to run them as you.

The prompt is FreeHand's, changed only where this harness differs. FreeHand's copyright and MIT licence are in `THIRD_PARTY.md`.

## What each agent reports

Measured on 2026-12-24:

| Agent | During a turn | At the end of a turn |
| --- | --- | --- |
| OpenCode 2.6.7 | nothing | one `usage_update` with `used` (the size of the conversation) and `cost.amount` in USD for the session so far, and the turn's `inputTokens`, `outputTokens`, `cachedReadTokens` and `totalTokens` in the turn's own `usage` |
| Claude Code (adapter 0.119.2) | `used`, and the plan in `_meta["_claude/rateLimit"].unifiedWindows.five_hour.utilization` (0.05 is 5 %) and `.seven_day.utilization`, each with `resetsAt` in seconds since 1970, about 1 s into the turn; `cost.amount` for the session so far once near the end | the same token fields and `cachedWriteTokens` |
| Pi (pi-acp 0.0.36) | `used` and `cost.amount` for the session so far, after every model reply | nothing |
| Codex (codex-acp 2.18.0, read in its code, not run) | `used` only, no cost | the token fields |
| `zhex` | its own events, `executor.Event.Usage` | `Reply.tokens` and `Reply.cost` |

So a limit is not checked at the same moment for every agent. OpenCode reports only at the end of a turn, so for OpenCode a limit works between turns, and one turn can go far past it. For Claude Code a plan limit bites about a second into a turn, and a cost limit at its end. For Pi a cost limit bites after the model's next reply. Codex sends no cost at all. Its plan comes only when asked: the request `quota/status` answers with `pools`, each with `meters` that have a label (`5h limit`, `Weekly limit`), `usedPercent`, a window (`PT5H`, `P7D`) and `resetsAt`. The runner asks it with `acp.request` before the first turn and after each one, never during a turn, and keeps the share as `5h 0%, 7d 31%`; a meter with no `usedPercent` or no window, such as credits, does not count, and an agent that answers `-32601` or with no pool has said nothing. Claude Code's cost is what the same work would cost through the API; on a plan it is not billed. Most of `totalTokens` is text read from the cache, which costs little.

## Limits and cost

A `max-cost` or `max-plan` limit is looked at with every usage report. When a limit is reached the turn is cancelled as at a time limit, the session is kept, and the task stops with `limit-reached` and stays `building`; raise the limit and run again to go on. A plan share saved in the task does not hold a new run back: only what the run itself has heard counts. For `codex` the plan is asked with `quota/status` before the first turn and after each one, never during a turn; a limit it answers before the first turn does not begin the task. The time the window starts again is kept with the plan, in the message and in `runner usage`. An agent that has reported no cost, or no plan, by the end of its first turn while a limit of that kind is set stops there with `limit-unknown`, with the session kept. A whole-command agent is treated the same. An agent reports cost for the session so far; the runner adds differences to `cost`, and when a resumed session starts again from 0 and reports a lower value than the last, it counts that value whole.

A cancelled agent gets up to 30 seconds to finish. The runner stops a silent agent after `timeout-ms` without output. For `zhex`, `max-cost` is checked before the next model call, so one model reply and the commands it asks for can run past it.

`runner usage` lists what each agent used in the last 24 hours and the last 5 hours, from the runner's own records. Every agent with a turn gets one line: how many turns it had, the dollars it spent or `cost not reported`, and the last plan it gave, with the time the window starts again when the agent gave one. A turn that failed or timed out counts too, so a line is written for every turn that began.

```bash
zhex run src/runner.zhex usage
```

The runner appends one line for each turn that begins to `~/.zhex-agents/usage.jsonl`, readable only by you. A line has the time, agent, model, dollars used that turn or `not reported`, the last plan the agent had given, and when its window starts again. It has no instruction, reply or path of the project. Set `ZHEX_USAGE_DIR` to keep the file in another folder. A task that runs on another machine leaves its usage lines on that machine.

## What this does not protect

The runner is not a sandbox. The agent runs as you, and `permissions` only answers the requests an agent sends. Give an agent only work you would let it do in your account.

For the `zhex` agent, commands are confined by default, but that confinement is not a full boundary. A command can use the network and can read any file that is not hidden. Checks under `## Done when` are confined by default too, but checks for other agents are not unless `check-confine: on`. The agent can still change the scripts and tests the checks run. Look for that when you review.

## Keys

Keys for model services go in `~/.zhex-agents/.env`; copy `.env.example` to start. `basics.key` takes a key from the environment, or else from `.zhex/.env` in the present folder when git does not track it, or else from that file, or else from `.env` in the present folder. It does not load a file into the environment, so programs an agent starts do not get the key. The key is never written to a file, a log, an error, or a saved conversation. The `zhex` agent uses `OPENROUTER_API_KEY`; the harness also removes that variable and other secret-named variables from every command, and hides the owner's keys and the `.env` in the folder it was started in.
