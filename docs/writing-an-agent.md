# Writing an agent

An agent is a Zhex program built on `agent.zhex`. This agent needs no account. Save it beside `agent.zhex`:

```zhex
use agent
use scripted

## File one request per run.
word main()
    let who = scripted.new(["filed"], [])
    agent.start(agent.Agent(name: "clerk", executor: who))
```

Try the longer example from this folder:

```bash
zhex run example.zhex init
zhex run example.zhex tell "File the receipt"
zhex run example.zhex run
zhex run example.zhex status
```

The clerk keeps its items, notes and session in `~/.zhex-agents/clerk/state.json`. A compiled agent takes `--home <folder>` and `run --step-limit <number>`. With `zhex run`, use `-home` and `-step-limit`. Zhex reserves flags that start with two dashes.

## Tell another agent: --llm

`agent.Agent` has a `guide`: the author writes what it is for, when not to use it, how to wait, what only the owner decides, what it never does, and the few tables or sentences only this program can give. `guide.zhex` writes the pages from that and from the framework's own tables, so the page cannot say something else than the program does. An agent without a guide still answers with what the framework knows.

```zhex
use agent
use guide

word main()
    let who = scripted.new(["filed"], [])
    let manual = guide.Guide(
        purpose: "File receipts in the home folder.",
        owner: "The owner decides when a receipt is accepted.",
        never: "It never contacts the network.")
    agent.start(agent.Agent(name: "clerk", executor: who, guide: manual))
```

`clerk --llm` prints one page in nine parts: what it is for, every way to talk to it, the commands with an example and what comes back, how to wait, exit statuses and what to do after each, what only the owner may decide, what it never does, how things stand now, and the names of the longer pages. `--llm config`, `--llm serve`, `--llm json` and `--llm files` print one longer page at a time. The first page is at most 4,000 characters and each other page at most 6,000, checked by a test. The text of a ticket or a reply is never on a page, since it is not to be trusted as an instruction.

`--llm` is looked at before any other word: no project, home folder, network or lock, and it changes nothing. Under `zhex run`, write `llm` instead of `--llm`, as in `zhex run example.zhex llm`. Every agent program also answers `status --json` with one version 1 document: `version`, `items` with `id`, `words`, `status`, `result`, and `notes` names.

The framework supplies the commands `init`, `tell`, `run`, `status`, `serve` and `--llm`, the options `--home` and `--step-limit`, `HOME`, exit statuses, the state and session documents and files, and the ACP methods and session options. The task fields in `task.zhex` (`fields()`) and the project fields in `project.zhex` (`fields()`) are one list with default, meaning, who writes it and an example; the parsers take their known names from that list, and a test compares the tables in `docs/` with it. Environment variables and commands are tables too. `ticket`, `reviewer`, `example`, `runner` and `chat` have guides.

## Events and state

Each event has a default. Give `agent.Agent` a word for any event you want to change.

- `init` runs once, when the file is missing. It starts with empty state. Repeating the command keeps your work.
- `receive` adds the words from `tell` as a new item marked `next`.
- `wake` leaves the state alone at the start of a run.
- `step` opens the conversation, sends the item's words and closes it. It sends the instructions once, when the conversation starts. It refuses questions unless you use `serve`. The reply becomes the result. The next step uses the same session, even on a later run.
- `failed` reports the error. The item stays `next` and the run exits 1.
- `rest` leaves the state alone when the run finishes its work or reaches its limit.

Events that change state return it. A step gets the executor, instructions and home in its context. Return `agent.Step(state, reply)` to finish the item, `agent.Step(state, reason, "blocked")` to block it and go on, or `agent.Step(state, result, "waiting")` to wait for the owner.

A run takes the first `next` item each time, up to 20 steps by default. It saves each step before printing the result. **An interrupted step runs again.** If a step changes anything outside the state file, make sure it can safely do so twice.

Only your account can read the state file. Only one run can hold the folder. A damaged file or a newer version stops the run. `status` shows the items and the names of the notes. It takes no lock, so it answers while a run is going.

## Hand out work

A planning step can append items to `state.items`. Give each a fresh positive id. Return the state with the step. The run takes the new items in turn. The plan and each item count toward the same step limit.

Use `job` to give a coding task to another agent. This step gives the item's words to Codex in a linked worktree:

```zhex
use agent
use job

## Finish the item when its checks pass.
word build(context: agent.Context, state: agent.State, item: agent.Item) -> Result<agent.Step, Error>
    let work = job.Job("build", item.words, ["just check", "just test"], "/work/app", "codex")
    let end = job.run(context, item, work) try
    if end.status == "building"
        return err(error.new("build", end.reason))
    if end.status == "blocked"
        return ok(agent.Step(state, end.reason, "blocked"))
    ok(agent.Step(state, end.reply))
```

A job has a `name`, `instruction`, list of `checks` and `workdir`. Its `agent`, `model`, `thinking`, `permissions`, `step-limit` and `machine` have the same defaults as a task file. Put the commands in `checks`. The runner sends failures back to the builder with the output. The job's step limit counts turns of the builder. A job with a `machine` runs on that machine.

`job.run` writes an ordinary task file in the agent's home at `jobs/<item id>-<name>.md` and runs it in the current process. The result has `status`, `reason` and `reply`, the last 2,000 characters of the answer. A task in `review` passed its checks. A `blocked` task needs an answer. A run that could not go on returns `building`. Returning an error from the step leaves the item ready to try again.

Keep the item id and job name the same on a retry. The task file stores the full path to the top of the linked worktree. You can name any folder in that worktree. Changing the worktree, instruction, checks or machine under the same name is an error.

A job in `building` continues its session. One in `review` or `blocked` returns its saved result. To send it back, call `job.again(context, item, work, words) try`. It adds the words as quoted feedback and runs the task again in the same session.

Each retry or send-back uses the permissions, model, thinking level and step limit you give it now. You can change the agent until it opens a session. After that, only the same agent can continue the job.

`job.run-all(context, item, jobs, 2) try` runs up to two jobs at once. Give each job a different name. The pool runs jobs in separate processes and keeps jobs in the same worktree apart. Results come back in the order given. Each task has a log beside it.

The pool starts `zhex run runner.zhex` from the current folder, or the command in `RUNNER`. To start the agent elsewhere, set `runner` on `agent.Agent` to a list such as `["zhex", "run", "/work/zhex-agents/runner.zhex"]` or `["/work/bin/runner"]`. The step gets that list in `context.runner`. A nonempty list takes precedence over `RUNNER`.

## A reviewer

`reviewer.zhex` is a small agent that reviews a change in a git repository, uncommitted work included. It changes nothing: when the agent it thinks with does, the files are put back and the review counts as void.

```bash
zhex run reviewer.zhex tell "/path/to/repository main..my-branch"
zhex run reviewer.zhex run
```

It thinks with Codex and Codex's own settings unless you say otherwise. Set `REVIEWER` to another known agent, `REVIEWER_MODEL` to a model, and `REVIEWER_THINKING` to a level that agent offers.

## Notes

A step can call `agent.note(state, "drawer", "seven") try` or `agent.forget(state, "drawer") try`. Both change the notes and return the state. They write nothing to disk. The run saves the notes with the finished item. The items and their results stay in `state.items` until you remove them.

The executor can end its reply like this:

```text
Filed the receipt.
note drawer: seven
forget old-drawer
```

Only the last unbroken group of valid lines changes the notes. The result here is `Filed the receipt.` Names use ASCII letters, digits and hyphens. A note needs some text on the same line. The runner treats it as text. A malformed line stays in the result.

The first request includes the notes. Later requests include them when the author changes them. The executor already knows its own changes. Set `note-limit` on the agent to change the default of 4,000 characters of note text. When the total is larger, the executor gets the names. It can end a reply with `recall drawer` to read one note. It gets up to three extra turns per item. At the limit the last reply becomes the result.

A step of your own can call `agent.converse`, as the clerk does. For more control, use `memory.fingerprint` before the turn, `memory.prompt` to prepare it and `memory.accept` to read the answer. After accepting the last reply, take a fresh fingerprint and save it in `state.told` with the session. Version 1 files start with no fingerprint. The next save writes version 2.

## Skills

Set `skills` on the agent to the full path of a folder. Give each skill its own folder. For example, write this in `file-it/SKILL.md`:

```markdown
---
name: file-it
description: File a receipt.
---

Use drawer seven.
```

The name must match the folder. Use up to 64 lowercase letters, digits and single hyphens between words. The description can have up to 1,024 characters. You can quote a description or continue it on indented lines. The reader ignores the entries under `metadata`. It prints the path of a bad skill on stderr and skips it. You can link a shared skill into the folder. The reader checks the requested name and follows links, so use only links you trust.

The first request lists names and descriptions. Executors that edit files also get the folder path beside each entry. Any executor can end a reply with `skill file-it` to get the body. Skill requests share the three extra turns with note requests.
