# zhex-agents

Programs that put coding agents to work, written in [Zhex](https://github.com/desireco/zhex). Give one a ticket: it lets OpenCode, Codex, Claude Code, Pi or our own agent build it in a folder of its own, runs your checks until they pass, and then waits for your answer. You can stop it at any point; the next run goes on where it was.

You can also [write an agent of your own](docs/writing-an-agent.md), and use it in an editor such as Zed.

## Install

You need [Zhex](https://desireco.github.io/zhex/docs/getting-started.html), `git`, and one coding agent that is signed in:

```bash
git clone https://github.com/desireco/zhex-agents
cd zhex-agents
./install.sh
```

That puts the program `ticket` into `~/.local/bin`. Some things need more:

| For | You also need |
| --- | --- |
| Codex, Claude Code or Pi | Node. `npx` fetches what connects them, the first time. |
| Our own agent, `zhex` | `bwrap`, and `OPENROUTER_API_KEY` in `~/.zhex-agents/.env`; start from `.env.example`. |
| Tickets by their GitHub number or a project board | `gh`, signed in. |
| A reviewer or trier that is an agent | `rsync`; `bwrap` too for `ticket try`. |

## Your first ticket

**1. Describe your project** once, in a file. This one lets OpenCode build and you review:

```markdown
---
repository: /work/app
base: main
worktrees: /work/app-tickets
builder: opencode
reviewer: me
---

Read AGENTS.md first. Write the tests before the change.

## Done when

- just test
```

```bash
ticket add app project.md
```

**2. Hand it a ticket**, by its GitHub number or as a Markdown file, and let it work:

```bash
ticket tell app 12
ticket run
```

**3. See what is going on**, from any folder, also while it works:

```text
$ ticket
app  12  building, 3 min  Greet people by name
```

**4. When it waits for you, look at the change:**

```text
$ ticket
app  12  waiting for you, 0 min, $0.21  Greet people by name

$ ticket show 12
branch: ticket-12
worktree: /work/app-tickets/ticket-12
round: 1
findings: none
checks:
- just test
files:
- greet.py
- test_greet.py
cd '/work/app-tickets/ticket-12'
git diff 41c0a7e..ticket-12
```

**5. Answer.** Send it back with what is missing, as often as you like, and run again; or accept it:

```bash
ticket change 12 "Greet everybody when there is no name."
ticket run
ticket approve 12
```

The work is on the branch `ticket-12`. Merging is yours, or set `land: push` in the project file and run `ticket land 12` to take an approved ticket to the base branch. The program never merges. You can also mend a ticket yourself: commit in its folder and run `ticket approve`; the project's checks run on your commit first.

If a builder stops blocked with unfinished work, `ticket change` commits what it left before sending it back. Files the checks made stay in the worktree and out of that commit.

A builder that works longer than 30 minutes at a stretch goes on in the same conversation, up to three times. `builder-timeout: 45` in the project file changes the minutes. It may take five turns in one go; then the ticket stops, and the next `ticket run` goes on in the same conversation. `builder-step-limit: 20` gives it more. Cost and plan limits hold over all of it.

With several subscriptions, give an order: `builder: luna, nexus`. When the first is used up, the work goes on with the next one. See [sources](docs/sources.md#use-them-in-turn). For one run: `ticket run app --builder "luna, nexus" --most 5.00`.

## Before you look

A trier can use the finished change as you would, and write down what it saw. Name it in the project file — there is no default:

```markdown
trier: opencode
trier-max-cost: 0.50

## Try

- The cache survives a second build.
```

Then, for a ticket that waits for you:

```bash
ticket try 12
ticket show 12
```

It works in a copy of the worktree, is refused at every permission, and looks for what the program deletes or writes and where, paths that lead out through `..` and links, a stop that the next run cannot go on from, limits that do not hold, and a guide that says something else. It is told to run every command with its own `HOME` and `TMPDIR`, never to start an agent or use the network, and that its copy has no `.git`. Its findings are kept with the ticket and `show` lists them; the commands it marks as seen are run once more, each in a fresh copy and confined under `bwrap`. `ticket change 12 --findings` sends them to the builder, and `--findings 1,3` sends only those; you may ignore them. With `trier-auto: yes` this happens at the end of every build, before the ticket waits for you; a try that fails still lets the ticket wait, with a line that says why. See [docs/tickets.md](docs/tickets.md).

| Commands | What they do |
| --- | --- |
| `ticket`, `ticket status`, `ticket help` | Show tickets (`--all` includes finished ones), or list the commands. |
| `ticket add`, `ticket projects` | Copy a checked project file to `~/.zhex-agents/projects/<name>.md`, or list projects. |
| `ticket tell`, `ticket run` | Hand a ticket number or Markdown file to a project, and work the projects that have work; `builders` in the project file sets how many tickets build at once (1 to 8). |
| `ticket show`, `ticket change`, `ticket approve` | Show a ticket, send it back (`--file`, `--findings` or `--new-instructions`), or finish it as done. |
| `ticket try` | Give a built ticket to the trier named in the project file, before you look at it. |
| `ticket land` | Take an approved ticket to the base branch; the owner only. |
| `ticket sources` | Show subscription files and reported usage limits. |
| `ticket board` | List, in board order, what would be taken from the board's `board-from` column, and why not for the rest; changes nothing. `ticket run` takes the same cards one at a time, up to `board-open`, puts fixed comments on their issues when they are ready, blocked or landed, and puts a landed ticket's card in `board-done` once its issue is closed. |
| `ticket clean` | List finished work's caches, copies and merged worktrees; `--yes` removes them. |
| `ticket --llm` | Tell another agent how to use it; `config`, `serve`, `json` and `files` give longer pages. |

## One task without tickets

Give the agent a linked worktree, never your main checkout:

```bash
git worktree add ../empty-case -b empty-case
```

Write `task.md` with the worktree path and checks under `## Done when`:

```markdown
---
status: next
workdir: /full/path/to/empty-case
---
Add a test for the empty list to the parser tests.
## Done when
- just test
```

`zhex run src/runner.zhex task.md` prints `review` and exits 0 when the checks pass. See [docs/tasks.md](docs/tasks.md) for every field, several tasks, and exit statuses.

## Talk with an agent

`harness`, one agent in your terminal, and `director`, a leader of several, are a project of their own: `zhex-harness`. They are built on what is here.

## For another agent

Every program can tell another agent how to use it. `ticket --llm` prints one page: what it is for, every way to talk to it, the commands, how to wait, exit statuses, what only you decide, what it never does, how things stand now, and the longer pages. One line in a project's `AGENTS.md` is enough: *for tickets, run `ticket --llm` first*.

`--llm config`, `--llm serve`, `--llm json` and `--llm files` print one longer page at a time. `runner --llm`, `reviewer --llm`, `write --llm` and `example --llm` work the same way. Under `zhex run`, write `llm` instead of `--llm`: `zhex run src/ticket.zhex llm`. It needs no project, account or state file, and changes nothing. `ticket status --json` prints one JSON document (version 1) for a program that wants data.

## An agent in Zed

Zed speaks the Agent Client Protocol. Add the agent under `agent_servers` in Zed's settings, then choose it in the Agent panel:

```json
{
  "agent_servers": {
    "Zhex clerk": {"type": "custom", "command": "zhex", "args": ["run", "/full/path/to/zhex-agents/src/example.zhex", "serve"]}
  }
}
```

## What it cost and limits

```bash
zhex run src/runner.zhex usage
```

This lists what each agent used in the last 24 hours and the last 5 hours: turns, dollars, and the share of your plan when the agent tells it.

A task can have a limit: `max-cost: 0.50` in dollars, or `max-plan: 80` for a share of your plan. At the limit it stops, and a higher one goes on in the same conversation. Not every agent can be stopped in the middle of a turn: see [limits](docs/agents.md).

## Cleaning up

`ticket clean` lists what finished work still holds, with sizes. `ticket clean --yes` removes done tickets' caches, review copies, and worktrees whose branch is merged into `base` and holds no change of its own. It leaves waiting or running work and unmerged branches alone. See [docs/tickets.md](docs/tickets.md) for details and where files are.

## Other pages

| Page | What is in it |
| --- | --- |
| [docs/sources.md](docs/sources.md) | Subscription files, limits and usage. |
| [docs/tickets.md](docs/tickets.md) | Tickets, project files, named projects, status and `--json`, review by yourself, cleaning up, where files are. |
| [docs/tasks.md](docs/tasks.md) | The task file and its fields, limits, exit statuses, several tasks, `runner --llm`. |
| [docs/agents.md](docs/agents.md) | Known agents, what each does without asking, models, limits, cost, keys. |
| [docs/checks.md](docs/checks.md) | Done-conditions and confined checks. |
| [docs/other-machines.md](docs/other-machines.md) | Running a task on another machine, `runner doctor`, installing the runner. |
| [docs/lead.md](docs/lead.md) | From a goal to finished work: `lead` plans, hands the steps to `ticket` and judges what comes back. |
| [docs/look.md](docs/look.md) | Several questions about a whole project, each finding checked by a second reader. |
| [docs/write.md](docs/write.md) | From a sentence to a ticket another agent can build, with questions for the owner and a check for gaps. |
| [docs/writing-an-agent.md](docs/writing-an-agent.md) | Everything to make an agent of your own: state, steps, questions to the owner, decisions, waiting, a journal, limits, jobs, notes, skills and the `--llm` guide. |
| [docs/serve.md](docs/serve.md) | Serving an agent over ACP, sessions, options, prompts, cancel, editors. |
| [docs/executors.md](docs/executors.md) | The executor shape, known agents, live agents, events, the endpoint. |
| [docs/developing.md](docs/developing.md) | Tests, modules, and how state is written. |

## Licence

MIT, see [LICENSE](LICENSE). What was taken over from others is in [THIRD_PARTY.md](THIRD_PARTY.md).
