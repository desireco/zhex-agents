# zhex-agents

A runner that steers coding agents, written in [Zhex](https://github.com/desireco/zhex).
You write a task file. The runner starts an agent, gives it the task, and keeps going until your own checks pass or the agent is blocked. It writes what happened back to the file after every step.

You need Zhex from 2026-12-25 or later, git, and at least one coding agent: OpenCode, Codex, Claude Code or Pi, signed in, or the built-in `zhex` agent with an OpenRouter key.

## The ticket agent

Build the one program with `./install.sh`. It compiles `ticket.zhex` and moves `ticket` into `~/.local/bin`, or into the folder you give it. Then, in any folder, the owner types:

```bash
ticket
ticket show 472
ticket approve 472
ticket change 472 "what to fix"
ticket tell zhex 480
ticket run
```

Read on under [The ticket agent](#the-ticket-agent-1) for project files, named projects and every command.

## Write an agent

This agent needs no account. Save it beside `agent.zhex`.

```zhex
use agent
use scripted

## File one request per run.
word main()
    let who = scripted.new(["filed"], [])
    agent.start(agent.Agent(name: "clerk", executor: who))
```

Try the longer example from this folder.

```bash
zhex run example.zhex init
zhex run example.zhex tell "File the receipt"
zhex run example.zhex run
zhex run example.zhex status
```

The clerk keeps its items, notes and session in `~/.zhex-agents/clerk/state.json`. A compiled agent takes `--home <folder>` and `run --step-limit <number>`. With `zhex run`, use `-home` and `-step-limit`. Zhex reserves flags that start with two dashes.

Each event has a default. Give `agent.Agent` a word for any event you want to change.

- `init` runs once, when the file is missing. It starts with empty state. Repeating the command keeps your work.
- `receive` adds the words from `tell` as a new item marked `next`.
- `wake` leaves the state alone at the start of a run.
- `step` opens the conversation, sends the item's words and closes it. It sends the instructions once, when the conversation starts. It refuses questions unless you use `serve`. The reply becomes the result. The next step uses the same session, even on a later run.
- `failed` reports the error. The item stays `next` and the run exits 1.
- `rest` leaves the state alone when the run finishes its work or reaches its limit.

Events that change state return it. A step gets the executor, instructions and home in its context. Return `agent.Step(state, reply)` to finish the item or `agent.Step(state, reason, "blocked")` to block it and go on.

A run takes the first `next` item each time, up to 20 steps by default. It saves each step before printing the result. **An interrupted step runs again.** If a step changes anything outside the state file, make sure it can safely do so twice.

Only your account can read the state file. Only one run can hold the folder. A damaged file or a newer version stops the run. `status` shows the items and the names of the notes. It takes no lock, so it answers while a run is going.

### Hand out work

A planning step can append items to `state.items`. Give each a fresh positive id. Return the state with the step. The run takes the new items in turn. The plan and each item count toward the same step limit.

Use `job` to give a coding task to another agent. This step gives the item's words to Codex in a linked worktree.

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

### A reviewer

`reviewer.zhex` is a small agent that reviews a change in a git repository, uncommitted work included. It changes nothing: when the agent it thinks with does, the files are put back and the review counts as void.

```bash
zhex run reviewer.zhex tell "/path/to/repository main..my-branch"
zhex run reviewer.zhex run
```

It thinks with Codex and Codex's own settings unless you say otherwise. Set `REVIEWER` to another known agent, `REVIEWER_MODEL` to a model, and `REVIEWER_THINKING` to a level that agent offers.

### The ticket agent

`ticket.zhex` is the example to start from. It takes a ticket, has one agent build it and another, or you, review it, sends the findings back, and leaves you a branch. `./install.sh` compiles it to one program, `ticket`, in `~/.local/bin` or the folder you name. `zhex run ticket.zhex …` still works; under `zhex run`, put an option that starts with `--` after `--`, as in `ticket change 463 -- --file findings.md`.

Write a project file once for each repository:

```markdown
---
repository: /work/app
base: main
worktrees: /work/app-tickets
prepare: npm ci
builder: zhex
builder-model: some/model
reviewer: codex
rounds: 3
---

Read AGENTS.md first. Write the tests before the change.

## Done when

- just check
- just test
```

Give the project a short name and its own home folder:

```bash
ticket add zhex project.md
ticket projects
```

`ticket add <name> <file>` checks the file and copies it to `~/.zhex-agents/projects/<name>.md`; its home is `~/.zhex-agents/projects/<name>/`. A name is letters, digits, `-` and `_`. Then hand it tickets, by number or as a Markdown file:

```bash
ticket tell zhex 463
ticket tell notes/idea.md
ticket run
```

A command may name its project as its first word: `ticket zhex show 473`; `tell` takes it as its first word too, as in `ticket tell zhex 480`. Without a name, a command takes the only project with that ticket; else the project whose repository or worktrees hold the present folder; else the only project there is. When it is still open, it refuses and lists the choices with the command to type. `PROJECT` and `--home` work as before and turn named projects off. An existing home such as `~/.zhex-agents/ticket` is not moved: to make it a named project, copy its project file to `~/.zhex-agents/projects/<name>.md` and move `~/.zhex-agents/ticket` to `~/.zhex-agents/projects/<name>`.

`ticket` alone and `ticket status` show every project's tickets, newest first, one line each: the project, the number, what happens now, the round when it is past the first, how long, the dollars when the agent reports them, and the title. What happens now is `waiting to start`, `preparing`, `building`, `checking`, `in review`, `waiting for you`, `blocked`, `done`, or `stopped` when the ticket is in the middle of its work and no run holds the folder. Finished tickets show for two days; `ticket status --all` shows the rest. A blocked ticket has its reason on a second line, cut to the width of the screen. `status` reads the files that are there, without a lock, so it answers while a run is going.

`ticket run` runs every project that has work, one after the other; `ticket run zhex` runs just that project. A ticket told while a run is going goes to `inbox/<id>.json` in the project's home, written whole and moved into place. The run takes the inbox up before it looks for its next ticket, and every later run does too; `status` shows such a ticket as `waiting to start`. Nothing is lost or taken twice when a run is stopped in between.

A ticket keeps the instructions and checks it began with, saved with it at its first step. When the project file has other ones now, `run` and `show` say so in one line. `ticket change <number> --new-instructions "words"` takes the project's new instructions and checks into the same conversation; the words are sent as feedback. Settings such as the model, limits, rounds and permissions are read from the project file each time.

The builder is told the runner's rules before your own: it may read and write only in its worktree, a shell command that goes elsewhere is refused, a refusal is not to be tried by another route, and how to report `blocked:`. A refusal the builder can work around goes back to it by itself, twice, before the owner is asked.

For each ticket it reads the text with `gh`, makes the branch `ticket-<number>` and a worktree from `base`, runs `prepare` there, and gives the builder the ticket with your instructions and checks. It commits what the builder left, and shows the whole change to the reviewer. Findings go back to the builder in the same conversation. When the reviewer agrees, the item is `done`; after `rounds` rounds without agreement it is `blocked` with the last findings. `show` shows the result: the branch, the last review, the files the commit adds, and the commands to look at the change.

The commit holds what the builder left and nothing else. Before the checks run, the runner notes what the worktree holds and keeps that with the job. A file that appears later, or a tracked file the builder had not changed, is left out of the commit and named in the report; a file the builder left that a check changed afterwards is committed as it is then. An untracked file a check makes is remembered with its contents for as long as the ticket is open, so every later round and every turn after a failed check leaves it out and names it in the report too; when the builder changes that file afterwards, it is the builder's and is committed. The report and `status` list the files the commit adds, so a stray file the builder itself added is seen.

### Review it yourself

Set `reviewer: me` to review each change yourself. No reviewer agent is started and no account is used. `reviewer: me` takes no `reviewer-model`, `reviewer-thinking` or `reviewer-permissions`; any of them is an error.

After the build is committed and its checks pass, the item is `waiting` and the run goes on with the next ticket. A run with only waiting items prints each with its `show` command and exits 0. `status` says which items wait and since when.

```bash
ticket show 463
ticket approve 463
ticket change 463 "missing case"
ticket change 463 --file findings.md
ticket run
```

The commands take the number or the Markdown file name you gave `tell`, and the number in a file's name as well: `show 469` finds a ticket told as `notes/469.md`. When two tickets share a name or a number, the command is refused and lists them with their full words. An unknown one is refused and lists the tickets that wait. `show` prints the branch, the worktree, the checks, the files the commit adds, the round, the findings of the round before, and `git diff <base>..<branch>` for the whole change; from the second round on it also prints the command for what changed since the last review.

`show` and `status` answer at once while a run is going: they only read files that are replaced whole. `approve` and `change` write the answer to the round's `result.json` first, which works during a run too. When no run holds the folder, they take the answer in at once. When one does, they say the answer is saved and that the next `run` takes it up. Only `change` for a `blocked` ticket has to wait for the run: it says so and changes nothing.

`approve` finishes the item as `done`. `change` sends the words, or the text of `--file <path>`, to the builder in its own session, and the next `run` builds the next round. At the last round, `change` blocks the item with those findings. `change` also takes a `blocked` item up again as the next round, including one blocked by a refused permission or the last round, and one blocked before its first build, which goes on at the step that failed. An answer for a ticket that is not waiting, or for a round that was already answered, is refused and changes nothing. If the branch changed after the build, `approve` and `change` refuse it and change nothing. The owner's answer is kept in the review folder's `result.json`, as an agent's is.

| Field | Default | Meaning |
| --- | --- | --- |
| `repository`, `base`, `worktrees` | required | The repository, where branches start, and the folder for worktrees. |
| `prepare` | none | One command, run once in each new worktree. |
| `builder`, `reviewer` | required | A known agent, `zhex`, or a whole command. `reviewer` may also be `me`. |
| `builder-model`, `builder-thinking`, and the same for `reviewer` | the agent's own | As in a task file. `zhex` needs a model. Not with `reviewer: me`. |
| `builder-permissions` | `refuse` | `refuse` or `allow-once`. A reviewer is always refused. |
| `rounds` | 3 | How often a change may be built and reviewed. |
| `commit-subject` | `{title} (#{number})` | The first line of the commit. `{number}` and `{title}` stand for the ticket. |

The text is given to the builder for every ticket. The checks come only from `## Done when` in this file. A list like that in a ticket is part of its text and runs nothing.

- **It never merges, pushes, or writes to a ticket.** That is yours.
- **Stopped at any point, the next run goes on** and does not repeat a build, a review or a branch that was finished.
- **A branch or worktree of that name that it did not make is left alone**, and the item is `blocked`.
- **Each round costs a turn or more of the builder and, unless the reviewer is you, the reviewer.** Builder and reviewer have to be named, so that no account is used by default.
- Before a review the worktree is copied to `~/.zhex-agents/ticket`, large ignored folders included, and deleted after it. An owner review does not copy the worktree. A review stopped in the middle keeps its copy until the review is taken up again or answered, and then removes it.

### What is kept on the disk

Each `zhex` session keeps its own build cache under its `tmp/` folder, in `~/.zhex-agents/zhex-sessions/<id>/tmp`; the conversation, the notes and the meter stay beside it. The cache is not shared: one session could then change what another one builds from. When a ticket is `done`, approved, the runner empties its sessions' `tmp/` folders; the conversation, the notes and the meter stay, so the session can still be continued. A ticket that waits or is blocked keeps everything, because it can still be continued. A named project's home is `~/.zhex-agents/projects/<name>/`; without a named project it is `~/.zhex-agents/ticket`. Its jobs, the review copies of the worktree, and `state.json` are there.

`clean` lists what finished work still holds, with sizes, and removes it only with `--yes`:

```bash
ticket clean
ticket clean --yes
```

It looks at the ticket agent's own home folder and at the `zhex` sessions its jobs name. It removes the caches of done tickets, their review copies, and their worktrees whose branch is merged into `base` and holds no change of its own; a worktree is removed with `git worktree remove`, so a change saved after the list was made is not lost, and when git refuses, `clean` says why and goes on with the others. A branch is merged when its commit is in `base`, or when its whole change is already there as after a squash; when in doubt it is not merged. It never touches work that is waiting or running, a branch that is not merged, or a folder it did not make. A folder that looks like one of its sessions but is not is listed as not its own and left alone; another agent's session id is left alone without a word. Sizes come from `du`, which does not follow links, so a link that leads out is not counted and a link that goes round is safe. It takes `state.lock` without waiting and says so when a run is going. Only paths this program made, resolved with `realpath` and inside the folders it expects, are removed, and a symbolic link is removed itself, never followed.

`PROJECT` names another project file. `--home` names another home folder. Either turns named projects off. `TICKET_WORKER` set to `zhex run ticket.zhex` works on two tickets at once. It needs `gh`, `rsync`, `flock` and `realpath`. `ticket help` or `ticket -h` lists the commands; an unknown command prints the same list and exits 1.

## Serve an agent

Run `./my-agent serve` or `zhex run example.zhex serve`. The agent speaks the Agent Client Protocol on standard input and output. Keep both streams for the protocol. In your own events, use `console.err` for messages.

To use a compiled agent in a task, put this line in the task file. The command runs from the top of the worktree.

```text
agent: ./my-agent serve
```

Each new session gets a folder under the agent's home, `sessions/<id>`. It has its own `state.json` and `state.lock`. Loading the id continues that state. The step's `context.home` is the session folder. The default step opens the executor in the client's work folder and passes permission questions back to the client. A task's `model` and `thinking` reach a served agent the same way as any other: through the session config options it offers.

The client sees and changes the model and the thinking level the agent thinks with, as session config options: the same values, names and present choice as the executor offers, in its order. Other options of the executor stay hidden; its permission mode is the program's to choose. There is always at least one model to choose, and one is chosen already: the executor's own until another is picked, so a new thread works at once. An executor that names no models gives one, `Default`, and choosing it changes nothing. A choice belongs to the conversation: it is kept in the session's folder, used by its next turn, and there again when the session is loaded, in the same program or a later one. It never changes the settings of the harness. Another model can change the thinking levels on offer, and the answer has the complete list. When a kept model is no longer offered, the executor's own is used, and the agent says so once in the conversation. Learning the options starts the harness, which the first turn then uses, so it is not started twice; when that fails, the session opens all the same, with `Default` alone, and the first turn gives the error. Give `agent.Agent` `choose-model: false` to keep the model it was given.

A text prompt adds one item and runs up to 20 steps, the same default as `run`. If work remains at the limit, the stop reason is `max_turn_requests`. The remaining items stay `next`. Only one prompt can run in a session at a time.

Each saved step sends a progress update. The final message gives the new item's result, or `blocked: ` and its reason. A failed step returns a protocol error. Its item stays next.

A cancel takes effect when `std/acp` reads it. During a prompt it reads input while waiting for the client to answer a request, such as a permission. Sending progress does not read input. Once the agent sees a cancel, it finishes the current step, saves it and answers `cancelled`. A long step cannot be interrupted this way. With no request to the client, the whole prompt can finish before the agent reads the cancel.

## Chat in the terminal

Run `zhex run chat.zhex` in the folder you want to work in. Type a request and watch the agent work. The screen starts the very program that is running as a worker: a compiled chat itself, or `zhex run` with the full path of `chat.zhex`. If it cannot tell, it stops and names `CHAT_WORKER`. Set `CHAT_WORKER` to another command, such as a compiled chat or a copy of `chat.zhex` elsewhere.

The screen is a plain scrolling terminal. What the model says stays in the scrollback. A command it runs is one line, with its result folded away. Only the last lines, the input line and the meter are redrawn. Long requests are wrapped whole in the scrollback. The input line shows its end. Words wrap at spaces, and a wide character takes two columns. The meter shows the size of the conversation, total tokens, cost and time, and while a turn is working it shows how many seconds it has worked. `NO_COLOR` turns off colours. Control characters in model or command text are shown as safe text.

You can type while the agent works. The message is shown as waiting and given to the executor when its present turn ends. The harness does not take it between its own steps. The screen waits for a key with `terminal.read-key` and for a line from the worker with `proc.read-line`, in turn, a few milliseconds each. Both keep what has not arrived, so no new word is needed.

Ctrl-C stops the present turn and keeps the conversation. A second Ctrl-C ends the program. On an empty line with nothing running, Ctrl-C or Ctrl-D ends the chat. Questions show their choices with numbers and wait for one. Enter alone grants nothing. When a question appears, the draft is set aside and keys are ignored for half a second. The terminal is restored on every way out, including a failed worker.

The commands are `/help`, `/output` for the whole output of the last command, and `/quit`. No other slash commands are sent to the executor.

Choose the executor with `--agent`, `--model` and `--thinking`, as in a task file. Under `zhex run`, put them after `--`:

```bash
zhex run chat.zhex -- --agent codex --model gpt-6.2-astra
zhex run chat.zhex -- --agent zhex --model openrouter-model
zhex run chat.zhex -- --agent codex --continue
```

The default agent is `opencode`. `--agent zhex` needs `--model` and works confined in the present folder, which must be in a git repository. `--continue` takes up the last conversation of this folder with the same agent. Conversations are kept in `~/.zhex-agents/chat`, readable only by their owner.

When output is not a terminal there is no screen. The program makes one request from the arguments or from standard input, prints the reply as plain text, and its exit status says how it went.

## Notes

A step can call `agent.note(state, "drawer", "seven") try` or `agent.forget(state, "drawer") try`. Both change the notes and return the state. They write nothing to disk. The run saves the notes with the finished item. The items and their results stay in `state.items` until you remove them.

The executor can end its reply like this.

```text
Filed the receipt.
note drawer: seven
forget old-drawer
```

Only the last unbroken group of valid lines changes the notes. The result here is `Filed the receipt.` Names use ASCII letters, digits and hyphens. A note needs some text on the same line. The runner treats it as text. A malformed line stays in the result.

The first request includes the notes. Later requests include them when the author changes them. The executor already knows its own changes. Set `note-limit` on the agent to change the default of 4,000 characters of note text. When the total is larger, the executor gets the names. It can end a reply with `recall drawer` to read one note. It gets up to three extra turns per item. At the limit the last reply becomes the result.

A step of your own can call `agent.converse`, as the clerk does. For more control, use `memory.fingerprint` before the turn, `memory.prompt` to prepare it and `memory.accept` to read the answer. After accepting the last reply, take a fresh fingerprint and save it in `state.told` with the session. Version 1 files start with no fingerprint. The next save writes version 2.

## Skills

Set `skills` on the agent to the full path of a folder. Give each skill its own folder. For example, write this in `file-it/SKILL.md`.

```markdown
---
name: file-it
description: File a receipt.
---

Use drawer seven.
```

The name must match the folder. Use up to 64 lowercase letters, digits and single hyphens between words. The description can have up to 1,024 characters. You can quote a description or continue it on indented lines. The reader ignores the entries under `metadata`. It prints the path of a bad skill on stderr and skips it. You can link a shared skill into the folder. The reader checks the requested name and follows links, so use only links you trust.

The first request lists names and descriptions. Executors that edit files also get the folder path beside each entry. Any executor can end a reply with `skill file-it` to get the body. Skill requests share the three extra turns with note requests.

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

## See what agents used

`runner usage` lists what each agent used in the last 24 hours and the last 5 hours, from the runner's own records. Every agent with a turn gets one line: how many turns it had, the dollars it spent or `cost not reported`, and the last plan it gave. A turn that failed or timed out counts too, so a line is written for every turn that began.

```bash
zhex run runner.zhex usage
```

The runner appends one line for each turn that begins to `~/.zhex-agents/usage.jsonl`, readable only by you. A line has the time, agent, model, dollars used that turn or `not reported`, and the last plan the agent had given. It has no instruction, reply or path of the project. Set `ZHEX_USAGE_DIR` to keep the file in another folder. A task that runs on another machine leaves its usage lines on that machine.

## Run a task on another machine

Put `machine: sidian` in the task file. The value is a host name as `ssh` knows it: letters, digits, dots, hyphens and underscores, not starting with a hyphen, with an optional user before `@`. Without `machine`, nothing changes.

The task file at home is the one that counts. Before the claim, the runner connects once and checks the machine with `runner doctor`. If the runner is missing or has a different protocol version, git, the agent's command or the worktree is missing, or the machine cannot be reached, it names what is wrong and leaves the task untouched. Then one SSH connection carries the run. The far side keeps its copy in `~/.zhex-agents/remote/<id>.md`, readable only by its owner, and runs `loop.zhex` on it. The task sent there has no `machine` field. The state after each change comes back at once, and this side writes only the runner's own fields into the task file, so an edit you make during the run is kept. If you change the status away from `building`, the run there stops at the next change of state.

The run uses your SSH configuration for names, keys and known hosts. It runs `ssh -T -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=yes`, so it never asks for a password and never accepts an unknown host key. Set `ZHEX_SSH` to use another program in place of `ssh`.

The runner and the doctor start from the owner's login shell, `bash -l` when it exists and `sh` otherwise, so the agent and `npx` are found where the owner has them. What the login prints goes to the log, not into the JSON.

If the connection breaks, or you stop the run at home, the run there stops with its agent, and the task stays `building`. The next run continues the session there. No service is installed and nothing keeps running.

A machine needs:

- The compiled runner at `~/.zhex-agents/bin/runner`, installed with `runner machine install <host>`.
- `git`.
- The command for the task's agent, or for `agent: zhex` a key in `OPENROUTER_API_KEY` or `.env` there. This side never sends its key.
- The linked git worktree at `workdir`. Paths in the task are paths on that machine.
- `bwrap` for `agent: zhex` when `confine` is on, and for any agent when `check-confine` is on.

`runner machine install <host>` sends the running program itself when it is compiled, writes it beside `~/.zhex-agents/bin/runner`, moves it over, sets mode 700, and says what it did. Under `zhex run` it says to compile the runner first.

`runner doctor` prints as JSON what this machine has: the runner's version, git, bwrap, and each known agent's command and whether it is available. `runner doctor --machine <host>` shows it for another machine. Under `zhex run`, put options that begin with two hyphens after `--`, for example `zhex run runner.zhex -- doctor --machine sidian`.

## Run several tasks

Put task files in one folder and run them together:

```bash
zhex run many.zhex tasks
zhex run many.zhex tasks 4
```

It takes the `*.md` task files in the folder whose status is `next` or `building`, and runs at most `jobs` at a time, two by default. Each task is one ordinary run of `runner.zhex` in its own process, so one failure does not stop the others. What a run prints, on both streams, goes to `<task>.log` beside the task file (`task.md.log` for `task.md`). The command is `zhex run runner.zhex`; set `RUNNER` to replace it, split on spaces, for a compiled runner.

Tasks start by `priority`, lowest number first, tasks without one last, then by file name. Two tasks with the same worktree never run at once, however the folder is spelled: the second waits, while the first waiting task whose worktree is free starts. Each task starts at most once in one call. A Markdown file that is not a task is named and skipped.

It prints a line when a task starts and when it ends, then a summary with each task's status and reason. A blocked task's reason comes from the task file; one that could not go on shows the last line of its log. The exit status is 0 when every task is in `review`, 1 when some could not go on even if another is blocked, and 2 when some are blocked and none could not go on. With no task to run it says so and exits 0. Ctrl-C stops the running tasks and their agents and leaves them `building`, so the next call continues them.

## The task file

Fields come first, one `key: value` on each line between two `---` lines. Everything below them is the instruction, sent to the agent as it is.

| Field | Written by | Default | Meaning |
| --- | --- | --- | --- |
| `id`, `title` | you | none | For you. The runner does not use them. |
| `priority` | you | none | Lower numbers start first in `many.zhex`; tasks without one last. |
| `status` | both | required | See below. |
| `agent` | you | `opencode` | A known agent, or the whole command that starts one. See below. |
| `model` | you | empty | The model to use. Empty lets the agent's harness decide. Needed by `agent: zhex`. |
| `thinking` | you | empty | The thinking level to use. Empty lets the agent's harness decide. For `agent: zhex`, one of `low`, `medium` or `high`. |
| `workdir` | you | required | A folder in a linked git worktree. The agent works from the worktree's top folder. |
| `machine` | you | empty | The host to run the task on, as `ssh` knows it. Empty runs it here. |
| `permissions` | you | `refuse` | How to answer a permission request: `refuse` or `allow-once`. It does not turn off the harness confinement. |
| `max-cost` | you | `1.00` for `zhex`, none for others | The most dollars the agent may spend on this task, over all runs. At the limit the task stops with `limit-reached`; raise it to go on. |
| `max-plan` | you | none | A whole percentage from 1 to 100. The task stops with `limit-reached` when any plan window the agent reports reaches it. Not available for `codex`, because `std/acp` cannot send its `quota/status` request. |
| `confine` | you | `on` | `off` turns off the `zhex` agent's sandbox. It is an error for any other agent. |
| `check-confine` | you | `on` for `zhex` unless `confine: off`, else `off` | `on` runs the checks under `bwrap`; `off` runs them as you. |
| `check-writable` | you | empty | Folders a confined check may write, separated by spaces. Each is absolute or starts with `~/`. |
| `check-network` | you | `on` | `off` removes the network from a confined check with `--unshare-net`; loopback `127.0.0.1` still works inside. |
| `timeout-ms` | you | 1800000 | The limit for one turn: 30 minutes. |
| `check-timeout-ms` | you | 1800000 | The limit for one check: 30 minutes. |
| `step-limit` | you | 5 | The most turns in one run. |
| `session` | runner | empty | The agent's session, so the next run continues it. |
| `attempts` | runner | 0 | Turns that ended normally, over all runs. |
| `reason` | runner | empty | Why the task is blocked. |
| `reply` | runner | empty | The last 2,000 characters the agent said, as one quoted line. |
| `checks` | runner | empty | How each check went the last time, with the end of the output of one that failed. |
| `cost` | runner | `not reported` | Dollars used over all runs. An agent that gives none has `not reported`. |
| `plan` | runner | `not reported` | The last share of each plan window the agent gave, such as `5h 5%, 7d 46%`. An agent that gives none has `not reported`, never 0. |
| `session-cost` | runner | empty | The last session cost the agent reported, so a resumed session that starts again from 0 is added up right. |
| `dirty` | runner | empty | The worktree state the last builder turn left, taken before its checks ran. A ticket job's commit leaves out what is not in it. |
| `check-files` | runner | empty | The untracked files the checks made, with their contents. A ticket job's commit leaves them out until the builder changes them. |

A `max-cost` or `max-plan` limit is looked at with every usage report. When a limit is reached the turn is cancelled as at a time limit, the session is kept, and the task stops with `limit-reached` and stays `building`; raise the limit and run again to go on. A plan share saved in the task does not hold a new run back: only what the run itself has heard counts. An agent that has reported no cost, or no plan, by the end of its first turn while a limit of that kind is set stops there with `limit-unknown`, with the session kept. A whole-command agent is treated the same. An agent reports cost for the session so far; the runner adds differences to `cost`, and when a resumed session starts again from 0 and reports a lower value than the last, it counts that value whole.

The runner changes only its own lines and `status`. You can edit the file during a run: your changes are kept, and settings and instructions apply from the next run. A field the runner does not know is kept, with a note in case it is misspelled.

## The agents

Every agent except `zhex` is driven over the [Agent Client Protocol](https://agentclientprotocol.com). OpenCode speaks it itself. The others go through an adapter that `npx` downloads at a fixed version the first time, so they need Node.

| `agent:` | Checked on 2026-12-24 |
| --- | --- |
| `opencode` | Works: turns, resuming, timeouts, permissions. |
| `codex` | Works: turns, resuming, timeouts, permissions. |
| `claude` | Works: turns, resuming, timeouts, permissions. |
| `pi` | Works: turns, resuming, timeouts. **It never asks for permission.** |
| `zhex` | Built in. Works: bash, edits, transcript edits, limits, confinement. |

What each agent reports, measured on 2026-12-24:

| Agent | During a turn | At the end of a turn |
| --- | --- | --- |
| OpenCode 2.6.7 | nothing | one `usage_update` with `used` (the size of the conversation) and `cost.amount` in USD for the session so far, and the turn's `inputTokens`, `outputTokens`, `cachedReadTokens` and `totalTokens` in the turn's own `usage` |
| Claude Code (adapter 0.119.2) | `used`, and the plan in `_meta["_claude/rateLimit"].unifiedWindows.five_hour.utilization` (0.05 is 5 %) and `.seven_day.utilization`, each with `resetsAt` in seconds since 1970, about 1 s into the turn; `cost.amount` for the session so far once near the end | the same token fields and `cachedWriteTokens` |
| Pi (pi-acp 0.0.36) | `used` and `cost.amount` for the session so far, after every model reply | nothing |
| Codex (codex-acp 2.18.0, read in its code, not run) | `used` only, no cost | the token fields |
| `zhex` | its own events, `executor.Event.Usage` | `Reply.tokens` and `Reply.cost` |

So a limit is not checked at the same moment for every agent. OpenCode reports only at the end of a turn, so for OpenCode a limit works between turns, and one turn can go far past it. For Claude Code a plan limit bites about a second into a turn, and a cost limit at its end. For Pi a cost limit bites after the model's next reply. Codex sends no cost at all. Its plan comes only when asked: the request `quota/status` answers with `pools`, each with `meters` that have `meterId` (`primary`, `secondary`), `usedPercent`, a window and `resetsAt`. `std/acp` has no way to send that request, so Codex has no `max-plan` here. Claude Code's cost is what the same work would cost through the API; on a plan it is not billed. Most of `totalTokens` is text read from the cache, which costs little.

Any other agent that speaks the protocol works by its command, for example `agent: my-agent --acp`. That includes one you write in Zhex with `std/acp`.

A task's `model` and `thinking` choose the model and thinking level for that agent only, never for the harness's own settings. Empty lets the harness decide. Each time a session is opened or continued, the model is set first and then the thinking level, each found by its config option category (`model` or `thought_level`), not by its id. A value is matched as offered, without regard to case, or as the end of exactly one offered value after a `/`. If several match, the run fails and names them. An unknown value fails with `model-unknown` or `thinking-unknown` and up to five close offered values; an agent that offers no such option fails with `not-offered`. A wrong value stops the run before the first instruction, and the task file is left as it was, status included, so you can correct it and run it again. Each run's log has one line on stderr saying which model and thinking level are in use, including the harness's own; an option the agent does not offer and nobody asked for is left out.

A task keeps its session with the agent that started it. To hand it to another agent, clear `session` as well.

### The zhex agent

`agent: zhex` runs the harness in `harness.zhex`. It needs `model`. Its `thinking` is `low`, `medium` or `high` and is sent to the service as `"reasoning": {"effort": "<level>"}`; empty leaves it out. It calls OpenRouter at `https://openrouter.ai/api/v1` with `OPENROUTER_API_KEY`. Its sessions are folders under `~/.zhex-agents/zhex-sessions`; the task's `session` field holds the folder path. A session folder has `context/transcript.json`, `outputs/`, `tmp/`, `last-good.json` and `meter.json`. Only `context/` and `tmp/` are writable by commands; `outputs/` is readable, and `last-good.json` and `meter.json` are not writable.

It has one tool, `bash`, with `command` and `timeout_s` (120 by default, at most 3600). A result has the output, then `[exit N, T s]` or `[killed after T s]`. Bad arguments are answered to the model as an error, and nothing runs. Output over 20,000 characters keeps its beginning and end; the whole output is in `outputs/`, and the result names the file.

After each turn one line is added with the turn, the size of the conversation in tokens, tokens and cost so far, and minutes. Cost is kept in whole billionths of a dollar; a cost that cannot be read or does not fit is zero. The transcript is written after every turn, whole. The model may edit `context/transcript.json`; if it changed during a command, its version is sent next. If the edit is not valid or the service refuses it, the last good transcript comes back and the model is told in one line. On opening a session whose last tool call has no result, `[no result: the program stopped]` is added. Ctrl-C ends the turn, whether a command or the model is at work, and leaves the session ready to continue.

It ends when the model answers without a tool call. Limits are 100 turns, `run-tokens` and `max-cost` (0 for none). A limit fails with `limit-reached`, and the session can be continued with a higher one. The defaults are in `harness.Settings`, with `sessions`, `turns`, `run-tokens`, `max-cost`, `confine`, `writable`, `hidden` and `keep-env`. An empty `sessions` uses the endpoint setup's folder, or `~/.zhex-agents/zhex-sessions` when that is empty.

Commands are confined by default with `bwrap`. A command can write only in the worktree, `context/` and `tmp/`. `writable` adds folders. `hidden` adds folders or files a command cannot read; by default these are `~/.ssh`, `~/.gnupg`, `~/.aws`, `~/.config/gh`, `~/.codex`, `~/.claude`, `~/.local/share/opencode`, and any `.env` in the folder the program was started in, when they exist. `/run` is a fresh temporary folder, with only the system resolver bound back. The key's variable, socket variables, and every variable whose name has `KEY`, `TOKEN`, `SECRET`, `PASSWORD` or `CREDENTIAL` are removed from the command's environment, confined or not; `keep-env` names secret-named variables to pass anyway. `XDG_CACHE_HOME` and `GOCACHE` point under `/tmp`. Without `bwrap` the harness refuses to start with `not-confined`, unless `confine` is false or the task says `confine: off`. The `.git` of a linked worktree is outside the worktree and stays read-only, so the model cannot commit; the prompt says so.

The confinement is not a full boundary. A command can use the network and can read any file that is not hidden. Checks under `## Done when` run confined by default as well; see The checks. Set `check-confine: off` to run them as you.

The prompt is FreeHand's, changed only where this harness differs. FreeHand's copyright and MIT licence are in `THIRD_PARTY.md`.

### Permissions

The task's `permissions` becomes the `answer` word passed to the executor. With `permissions: refuse`, it picks the choice whose kind is `reject_once`, so an agent that asks to do something outside its rules is told no. OpenCode ends its turn at a refusal: then the runner tells it what was refused and lets it go on another way, and the third refusal in a run makes the task `blocked`, with what it wanted in `reason`. With `allow-once`, it picks `allow_once`, so every request is granted, one at a time.

- **OpenCode** is started so that it asks before touching files outside the worktree. Its own scratch folder, `/tmp/opencode`, is allowed. It does not ask for shell commands that write elsewhere in a way it cannot see.
- **Codex** is started with its own sandbox, which allows writing in the worktree and in temporary folders, and asks for the rest. A git commit in a linked worktree writes to the main repository, so Codex needs `allow-once` to commit.
- **Pi** never asks. `refuse` does not hold it back: on 2026-12-24 it wrote a file outside the worktree. The runner says so when it starts.
- **Claude Code** is started in its "accept edits" mode. It edits files in the worktree and runs simple shell commands there without asking, and asks for the rest: on 2026-12-24 a write outside the worktree, `python3`, `git add` and `git commit` were all refused under `refuse`. The runner still runs the checks, but give it `allow-once` when it has to run programs itself. In its own "auto" mode it decides by itself, and wrote outside the worktree without asking.

## Executors

An executor is anything that can answer a request: a coding agent with a live session, a model behind an API, the harness of our own, or a script in a test. It has a name, says whether it edits files (`edits-files`), and opens a conversation with `open(session, folder)`. An empty session starts a new one; a saved one continues it. Several executors can be used in one program.

A conversation keeps its session id and stays open between turns. `say(words, answer)` sends words and returns a reply: its words, how the turn ended, and what it used. While it works, the executor can ask a question, such as a permission. `answer` receives the question and returns one of its choices. The program decides the answer: a fixed rule, a person at the terminal, or another executor. `close` ends the conversation.

The session id is only text to the program that keeps it. A coding agent keeps the conversation itself; an endpoint has none, so our side stores it. An executor's failures use the runner's codes: `not-signed-in`, `turn-timeout`, `permission-refused` and `turn-failed`.

`known.agent("codex")` gives the executor for a known agent, using the harness's own model and thinking level. Pass a `known.Choice` to choose them or the time limit: `known.agent("codex", known.Choice(model: "gpt-6.2-astra", thinking: "high"))`. Its `timeout-ms` defaults to 30 minutes, and its `model` and `thinking` default to empty. `live.zhex` makes an executor from any command that speaks the Agent Client Protocol; its `new` takes the name, command, time limit, model and thinking level, with the last three optional. `scripted.zhex` is an executor for tests; `scripted.with-models` offers what a test says.

A conversation also says what it thinks with. `talk.choices` gives the models and thinking levels it offers, in order, with the ones in use, and `talk.choose(model, thinking)` makes a choice hold for that conversation alone, answering with what it offers now. `live.zhex` reads both from its agent. `endpoint.zhex` and the harness have the one model they were given, and the thinking levels `low`, `medium` and `high`, with the level they were given in use. An executor that offers none has empty lists.

An executor can report what happens while it works with an `executor.Event`: text that arrived, a command that started, a command that ended with its status and output, and usage. Give a word that receives events in `known.Choice(events: ...)` for a live agent or `harness.Settings(events: ...)` for the harness. The default word ignores them. The endpoint sends its text as it arrives.

`endpoint.zhex` calls a model service directly over the OpenAI chat completions format. An `endpoint.Setup` holds a name, an address, a model, the name of the key variable, a folder for conversations, a time limit, token limits for a reply and a run, and a thinking level sent as OpenRouter's reasoning effort, with defaults for the rest. `max-tokens` limits one reply and 0 leaves it out of the request. `run-tokens` limits all turns of one executor value together, over all its conversations. It streams each reply and saves the conversation to one owner-only file per session after each whole reply. Tool calls come back in `executor.Reply` for the harness to act on, and `tokens` and `cost` say what the service used. Failures use `not-signed-in`, `no-credit`, `busy`, `too-long`, `cut-short`, `turn-timeout`, `limit-reached`, or `endpoint`. A busy service is tried again within the setup's retry limit, waiting as long as `Retry-After` says or longer each time, unless that wait would pass the turn's time limit. It cannot edit files, so `loop.run-with` refuses it before a task is claimed.

`endpoint.send(setup, messages, tools)` sends a list of `endpoint.Message` values with `endpoint.Tool` definitions and returns the reply, keeping no conversation. A message can carry `tool-calls`, or be a `tool` message with its `tool-call-id`. The conversation executor uses `endpoint.send` too. `harness.zhex` makes an executor that edits files from an endpoint setup and `harness.Settings`.

## The checks

List the commands that decide whether the task is done under `## Done when`, one `- ` item each. When the agent reports `done`, the runner runs them in the worktree, in order.

- **All pass:** the task goes to `review`.
- **One fails or runs too long:** the rest are skipped. The agent gets the task again with the command, its exit status and the end of its output, and that uses up a step.
- **One cannot run at all**, because no such program exists: the task is `blocked`, since the task file is what needs fixing.

A task needs at least one check; without any it is `blocked` before the agent starts. Commands are split on spaces and run without a shell, so pipes and quotes do not work. Put those in a script.

Checks run as you unless they are confined. A confined check runs under `bwrap` in the worktree. It may write in the worktree, in its own temporary folder mounted at `/tmp` that lasts for the run, and in the folders named by `check-writable`. The rest of the disk is read-only, the hidden paths listed for the harness are hidden, and the worktree's `.git` stays read-only, so a check that needs git to write gets a clear failure from git. `check-network: off` takes the network away; `127.0.0.1` still works inside because bwrap brings loopback up. `GOCACHE` points under `/tmp` unless `~/.cache/go-build` is named in `check-writable`, when it points there. Caches such as `~/.cache/go-build` and `~/go` are read-only unless named.

`check-confine` defaults to `on` when `agent` is `zhex` and `confine` is not `off`, and to `off` for every other agent. Only the `zhex` agent is confined by default. OpenCode, Codex, Claude Code and Pi are not confined by the runner, and their checks are not confined unless `check-confine: on`. Codex's own sandbox ends where the checks begin. When a check is to be confined and `bwrap` is missing, the task is not claimed and the error says to install bubblewrap or set `check-confine: off`.

The summary in the task file is the same as before, except that a confined check is marked `(confined)`.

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
- **A turn can run past its limit, and how far depends on the agent.** The runner checks a cost or plan limit with every usage report and stops the turn there. OpenCode sends its one usage report at the end of a turn, so for OpenCode a limit works between turns only, and one turn can go far past it. Claude Code gives its plan about 1 s into a turn and its cost at the end, Pi its cost after every model reply. A cancelled agent gets up to 30 seconds to finish. The runner stops a silent agent after `timeout-ms` without output. For `zhex`, `max-cost` is checked before the next model call, so one model reply and the commands it asks for can run past it.

## What this does not protect

The runner is not a sandbox. The agent runs as you, and `permissions` only answers the requests an agent sends. Give an agent only work you would let it do in your account.

For the `zhex` agent, commands are confined by default, but that confinement is not a full boundary. A command can use the network and can read any file that is not hidden. Checks under `## Done when` are confined by default too, but checks for other agents are not unless `check-confine: on`. The agent can still change the scripts and tests the checks run. Look for that when you review.

## The code

- `agent.zhex` — the state, events and commands for an agent. `example.zhex` runs a scripted clerk.
- `chat.zhex` — the terminal chat command and its worker.
- `screen.zhex` — the pure words that decide what the chat screen draws.
- `ticket.zhex` — the ticket agent. `project.zhex` reads its project file, `choose.zhex` picks a named project, `inbox.zhex` holds tickets told during a run, `status.zhex` makes the status lines, `checkout.zhex` makes its branches and worktrees, and `review.zhex` holds a review.
- `install.sh` — compiles `ticket.zhex` to one program and moves it into `~/.local/bin` or the folder given.
- `reviewer.zhex` — the reviewer by itself.
- `job.zhex` — tasks an agent hands out from a step.
- `serve.zhex` — sessions, prompts and permissions over the Agent Client Protocol.
- `memory.zhex` — notes, prompts and replies.
- `skills.zhex` — skill folders and their instructions.
- `runner.zhex` — the command for one task.
- `many.zhex` — the command that runs several tasks.
- `pool.zhex` — the many-task scheduler.
- `loop.zhex` — the claim, the turns and the report.
- `usage.zhex` — what a run counts of an agent's use, the usage file and the `runner usage` report.
- `checks.zhex` — the done-conditions, run confined when the task says so.
- `known.zhex` — the agents known by name.
- `executor.zhex` — the shape of everything that can answer a request.
- `live.zhex` — the executor for any agent over the Agent Client Protocol.
- `endpoint.zhex` — the executor and `send` word for a chat completions model service.
- `sandbox.zhex` — the bwrap confinement: folders, hidden paths and the environment without secrets.
- `harness.zhex` — the coding agent: bash, transcript, meter, limits and confinement.
- `prompt.zhex` — the harness system prompt, adapted from FreeHand.
- `THIRD_PARTY.md` — FreeHand's copyright and licence.
- `scripted.zhex` — the scripted executor for tests.
- `task.zhex` — reading and changing the task file.
- `remote.zhex` — both sides of a run on another machine.
- `doctor.zhex` — what a machine has, and the check before a remote run.
- `install.zhex` — sending the compiled runner to another machine.

## Keys

Keys for model services go in `.env`, which git ignores. Copy `.env.example` to start. `endpoint.zhex` reads the key from the environment, or else from `.env` itself. It does not load `.env` into the environment, so programs an agent starts do not get the key. The key is never written to a file, a log, an error, or a saved conversation. The `zhex` agent uses `OPENROUTER_API_KEY`; the harness also removes that variable and other secret-named variables from every command, and hides `.env` in the folder it was started in.

## Tests

The tests use a scripted agent, a scripted executor, and a stand-in chat server on `127.0.0.1`, so they need no outside network and no account or real key. They do need git, `ps`, `kill`, `stat`, `du`, `mktemp`, `ln`, `realpath`, `bwrap`, and `python3` for the terminal tests. The remote tests use a stand-in for `ssh` set with `ZHEX_SSH`, and also need `mkfifo` and `setsid`.

The runner and the harness build into one native binary:

```bash
zhex compile --target=native -o /tmp/runner-native runner.zhex
```

`./test.sh` runs everything a change has to pass: the format, every test file, four at a time, and the examples in the comments. It ends with the number of tests that ran. `JOBS` changes how many files run at once, and `ZHEX=/path/to/zhex ./test.sh` names a `zhex` that is not on your PATH. One file alone: `zhex test loop.test.zhex`.

GitHub runs the same script on every push to `main`, every pull request, and once a day, with Zhex built from its `main` branch: the programs here need it, so a change there can break them.

To run the command tests against a compiled clerk, set `AGENT_BINARY` to the binary inside the output folder.

```bash
zhex compile --target=native -o /tmp/lifecycle-448-native example.zhex
AGENT_BINARY=/tmp/lifecycle-448-native/lifecycle-448-native zhex test agent.test.zhex
```
