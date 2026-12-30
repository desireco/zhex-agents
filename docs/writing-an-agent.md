# Writing an agent

An agent is a Zhex program built on `src/agent.zhex`. This agent needs no account. Save it in `src/` beside `agent.zhex`:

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
zhex run src/example.zhex init
zhex run src/example.zhex tell "File the receipt"
zhex run src/example.zhex run
zhex run src/example.zhex status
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

`clerk --llm` prints one page in nine parts: what it is for, every way to talk to it, the commands with an example and what comes back, how to wait, exit statuses and what to do after each, what only the owner may decide, what it never does, how things stand now, and the names of the longer pages. `--llm config`, `--llm serve`, `--llm json` and `--llm files` print one longer page at a time. The first page is at most 5,000 characters, the config page at most 9,000, and each other page at most 6,000, checked by a test. The text of a ticket or a reply is never on a page, since it is not to be trusted as an instruction.

`--llm` is looked at before any other word: no project, home folder, network or lock, and it changes nothing. Under `zhex run`, write `llm` instead of `--llm`, as in `zhex run src/example.zhex llm`. Every agent program also answers `status --json` with one version 1 document: `version`, `items` with `id`, `words`, `status`, `result`, and `notes` names.

The framework supplies the commands `init`, `tell`, `run`, `answer`, `status`, `help`, `serve` and `--llm`, the options `--home` and `--step-limit`, `HOME`, exit statuses, the state and session documents and files, and the ACP methods and session options. The task fields in `task.zhex` (`fields()`) and the project fields in `project.zhex` (`fields()`) are one list with default, meaning, who writes it and an example; the parsers take their known names from that list, and a test compares the tables in `docs/` with it. Environment variables and commands are tables too. `ticket`, `reviewer`, `example`, `runner` and `chat` have guides.

## Events and state

Each event has a default. Give `agent.Agent` a word for any event you want to change.

- `init` runs once, when the file is missing. It starts with empty state. Repeating the command keeps your work.
- `receive` adds the words from `tell` as a new item marked `next`. One of your own looks at the words first, refuses with an error what is no use, and ends with `ok(agent.add(state, words))`.
- `wake` leaves the state alone at the start of a run.
- `step` opens the conversation, sends the item's words and closes it. It sends the instructions once, when the conversation starts. It refuses questions unless you use `serve`. The reply becomes the result. The next step uses the same session, even on a later run.
- `failed` reports the error. The item stays `next` and the run exits 1.
- `rest` leaves the state alone when the run finishes its work or reaches its limit.

Events that change state return it. A step gets the executor, instructions and home in its context. Return `agent.Step(state, reply)` to finish the item, `agent.Step(state, reason, "blocked")` to block it and go on, or one of the answers below, which let it wait or go on.

A run takes the first `next` item each time, up to 20 steps by default. It saves each step before printing the result. **An interrupted step runs again.** If a step changes anything outside the state file, make sure it can safely do so twice.

Only your account can read the state file. Only one run can hold the folder; what you `tell` or `answer` meanwhile is taken up before its next step. A damaged file or a newer version stops the run. `status` shows the items and the names of the notes. It takes no lock, so it answers while a run is going.

## The exact words

`zhex doc src/agent.zhex` prints every public word of a module with its types and what it is for; the records stand at the top of each file. The parts below are in `agent.zhex`, `decide.zhex`, `watch.zhex`, `journal.zhex` and `budget.zhex`.

## Work in steps

A step can stop in the middle and go on in the same run. What it hands over is saved first, so a stop repeats only the phase it was in:

```zhex
use agent

word build(context: agent.Context, state: agent.State, item: agent.Item) -> Result<agent.Step, Error>
    if context.phase == ""
        return ok(agent.next(state, "write", "the plan"))
    ok(agent.Step(state, "written from " + context.data))
```

`context.phase` and `context.data` are what `agent.next` was given. Use `json.encode` and `json.decode` for a record. Data stays with the item until the step gives new data or the item is finished. Every phase counts as a step of the run.

## Ask the owner

```zhex
use agent

word order(context: agent.Context, state: agent.State, item: agent.Item) -> Result<agent.Step, Error>
    if context.answer == ""
        return ok(agent.ask(state, "Order " + item.words + "?", ["yes", "no"]))
    ok(agent.Step(state, "the owner said " + context.answer))
```

The item waits. `status` shows the question, and the owner answers with `answer 1 yes`, also while a run is going. The next run calls the step again with `context.answer` and `context.question`. Leave the choices out to take any words. In a served conversation, what the owner says next is the answer. An answer is taken once; one that comes late for an earlier question is not taken for the new one.

## Let the model decide

```zhex
use agent
use decide

word sort(context: agent.Context, state: agent.State, item: agent.Item) -> Result<agent.Step, Error>
    let found = decide.one(context, "What to do with this letter?\n\n" + item.words, [
        decide.Way("reply", "it needs an answer", {"words": "the answer"}),
        decide.Way("keep", "it needs none")]) try
    ok(agent.Step(state, found.name + " " + decide.field(found, "words")))
```

The model picks one way and gives its fields and a reason. **Nothing else it says has any effect.** `found.name`, `found.why` and `decide.field(found, "words")` give what was decided; every field you named is there and says something. An answer in another form is refused and asked for again, twice; then the step fails with the code `no-decision`. With a word as the last argument, `decide.one(context, question, ways, allowed)`, your program refuses what is not allowed now: it returns what is wrong, or `""`, and the model is told. Each decision is a new conversation without permissions, so put all it needs into the question. It thinks in an empty folder; to let it read something, give a copy of it as the last argument, `look-in`. A field is still text from a model: check it before it becomes a path or a command.

## Wait for something outside

```zhex
use agent
use watch

word inbox(context: agent.Context, state: agent.State, item: agent.Item) -> Result<agent.Step, Error>
    if context.seen == ""
        return ok(agent.until(state, watch.path("/home/you/inbox")) try)
    ok(agent.Step(state, "new: " + context.seen))
```

`watch.path` waits for a change of a file, or of the files directly in a folder. `watch.command` waits until a command prints something else; its parts are given as a list and no shell reads them. It can watch files beside it, as `also`. `watch.after(duration.from-milliseconds(60_000))` waits for a length of time, and `watch.until` for an instant. Make the watch before you read what it watches, so that nothing is missed in between. A file of more than 64 KB is not read: it counts as changed when its size or the time of its last change is another one.

`context.seen` says what is new and is never empty then: the names of the files, what was printed, or the time that has come.

No model is asked while an item waits. A plain `run` looks once and ends; `run --stay` stays and looks, each watch as often as its `every-ms` says, a minute by default. Ctrl-C ends it. Other items go on meanwhile, and a restart goes on waiting.

## Journal

Every agent keeps `journal.md` in its home, one for all served conversations too: one line for each start, question, answer, decision, wait and end, with the reason. Add your own with `agent.log(context, "words") try`. `agent.recent(context, 20) try` gives the last lines for a prompt, so that a new conversation knows what went before.

## Limits

```zhex
use agent
use budget
use scripted

word main()
    agent.start(agent.Agent(name: "clerk", executor: scripted.new([], []), limits: budget.Limits(max-cost: "2.00", max-turns: 100)))
```

`max-cost` in dollars, `max-turns` and `max-hours` hold over all runs and conversations of an agent's home, served ones and its own commands included. At a limit the run ends with `limit-reached` and the item stays; raise the limit to go on. Hours are the time spent in turns, not the time it waits. A limit is looked at between turns, so one turn can go past it. An executor that does not say what a turn costs is refused after its first turn when there is a `max-cost`. `status` shows what was used.

## Let the owner choose who thinks

`use own` gives three words for choosing an agent from environment variables. `own.chosen("CLERK")` gives the agent that the variable `CLERK` names, OpenCode without it, with `CLERK_MODEL` and `CLERK_THINKING`. `own.limits("CLERK", "2.00")` takes the limit from `CLERK_MAX_COST`, and `own.settings` says all four in the guide:

```zhex
agent.start(agent.Agent(
    name: "clerk",
    executor: own.chosen("CLERK") try,
    limits: own.limits("CLERK", "2.00"),
    guide: guide.Guide(settings: own.settings("CLERK", "files receipts", "2.00"))))
```

A test sets `CLERK_SCRIPT` to a file of answers with lines of `===` between them, and needs no account.

## Commands of its own

```zhex
use agent
use scripted

word count(context: agent.Context, state: agent.State, args: List<String>) -> Result<agent.State, Error>
    print(list.length(state.items))
    ok(state)

word main()
    agent.start(agent.Agent(name: "clerk", executor: scripted.new([], []), commands: [agent.Action("count", "count", "Prints how many items there are.", count(_, _, _))]))
```

`help` and `--llm` list them without more. With `writes: true` the state is locked while the command works, and what it returns is saved.

## All of it together

`look.zhex` is one that reads code with a strong model: several questions, a second reader for every finding, and a list, in less than 200 lines.

`reader.zhex` uses all of this in about 120 lines, and has nothing to do with code: it waits for texts in a folder, decides which topic each belongs to, asks when it is not sure, remembers the answers and keeps a list for each topic.

```bash
zhex run src/reader.zhex tell ~/inbox
zhex run src/reader.zhex run -stay
zhex run src/reader.zhex answer 1 "Garden"
zhex run src/reader.zhex topics
```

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

`job.run` writes an ordinary task file in the agent's home at `jobs/<item id>-<name>.md` and runs it in the current process. The result has `status`, `reason` and `reply`, the last 20,000 characters of the answer. A task in `review` passed its checks. A `blocked` task needs an answer. A run that could not go on returns `building`. Returning an error from the step leaves the item ready to try again.

Keep the item id and job name the same on a retry. The task file stores the full path to the top of the linked worktree. You can name any folder in that worktree. Changing the worktree, instruction, checks or machine under the same name is an error.

A job in `building` continues its session. One in `review` or `blocked` returns its saved result. To send it back, call `job.again(context, item, work, words) try`. It adds the words as quoted feedback and runs the task again in the same session.

Each retry or send-back uses the permissions, model, thinking level and step limit you give it now. You can change the agent until it opens a session. After that, only the same agent can continue the job.

`job.run-all(context, item, jobs, 2) try` runs up to two jobs at once. Give each job a different name. The pool runs jobs in separate processes and keeps jobs in the same worktree apart. Results come back in the order given. Each task has a log beside it.

The pool starts `zhex run src/runner.zhex` from the current folder, or the command in `RUNNER`. To start the agent elsewhere, set `runner` on `agent.Agent` to a list such as `["zhex", "run", "/work/zhex-agents/src/runner.zhex"]` or `["/work/bin/runner"]`. The step gets that list in `context.runner`. A nonempty list takes precedence over `RUNNER`.

## A reviewer

`reviewer.zhex` is a small agent that reviews a change in a git repository, uncommitted work included. It changes nothing: the agent it thinks with works in a copy that is thrown away.

```bash
zhex run src/reviewer.zhex tell "/path/to/repository main..my-branch"
zhex run src/reviewer.zhex run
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
