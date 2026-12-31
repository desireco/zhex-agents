# Developing

## Tests

The tests use a scripted agent, a scripted executor, and a stand-in chat server on `127.0.0.1`, so they need no outside network and no account or real key. They do need git, `ps`, `kill`, `stat`, `du`, `mktemp`, `ln`, `realpath`, `bwrap`, and `python3` for the terminal tests. The remote tests use a stand-in for `ssh` set with `ZHEX_SSH`, and also need `mkfifo` and `setsid`. The stand-in chat server holds a lock with the test program that started it and ends by itself when that program is gone, so a killed test leaves no server behind.

The runner and the harness build into one native binary:

```bash
zhex compile --target=native -o runner-native src/runner.zhex
```

`./test.sh` runs everything a change has to pass: the format, every test file, as many at a time as half the machine's processors and at least four, the examples in the comments, and the checks on these pages and their links. It ends with the number of tests that ran. `JOBS` changes how many files run at once, and `ZHEX=/path/to/zhex ./test.sh` names a `zhex` that is not on your PATH. One file alone:

```bash
zhex test src/loop.test.zhex
```

GitHub runs the same script on every push to `main`, every pull request, and once a day, with Zhex built from its `main` branch: the programs here need it, so a change there can break them.

To run the command tests against a compiled clerk, set `AGENT_BINARY` to the binary inside the output folder:

```bash
zhex compile --target=native -o clerk-native src/example.zhex
AGENT_BINARY=clerk-native/clerk-native zhex test src/agent.test.zhex
```

## How state is written

State is written whole, through `basics.replace` or `basics.write`, after every step. A program killed at any point goes on at the next run and repeats nothing that finished. Both write the new contents to a `.next` file and move it over the old one, so a reader sees the old file or the new one. Agent state uses a private file, syncs it, moves it into place and syncs the folder. Only one run holds a folder with a file lock; `status` and `show` take no lock because they only read whole files.

## Modules

All program and test modules live in `src/` (Zhex resolves `use <name>` next to the importing file). There are four layers. A module uses only its own layer and the ones above it here, and `src/layers.test.zhex` checks that. An agent that has nothing to do with code needs the first two.

### 1. The framework

What every agent is made of. `reader.zhex` below uses all of it.

- `agent.zhex` — the items, their steps, the state and the commands of an agent.
- `decide.zhex` — one decision from a model; `watch.zhex` — waiting for something outside; `journal.zhex` — what happened; `budget.zhex` — the limits of the whole agent; `mail.zhex` — what the owner says during a run.
- `memory.zhex` — notes; `skills.zhex` — skill folders.
- `executor.zhex` — the shape of everything that can answer a request; `scripted.zhex` — one that follows a script, for tests.
- `serve.zhex` — the agent in an editor, over the Agent Client Protocol.
- `guide.zhex` — the `--llm` pages.
- `basics.zhex` — where files go and how they are written; `frontmatter.zhex` — the settings on top of a Markdown file; `money.zhex` — dollars.

### 2. What answers

- `known.zhex` — the agents installed on the machine, by name; `own.zhex` — those and our own, and the one the owner chose for a program; `ask-keys.zhex` — which of the owner's keys an agent is started without.
- `live.zhex` — any agent that speaks the Agent Client Protocol; `endpoint.zhex` — a chat completions service.
- `harness.zhex` — the `zhex` coding agent: bash, transcript, meter and limits; `scripting.zhex` — what it is told about Zhex and the tools; `sandbox.zhex` — what its commands may reach; `outside.zhex` — what it may ask to run without the sandbox.

### 3. Work on code

- `git.zhex` — git run safely, and copies of a worktree; `base.zhex` — a copy of a project's base for one decision; `checkout.zhex` — a branch and worktree of one's own.
- `task.zhex` — the task file; `loop.zhex` — an agent works on it until its checks pass; `checks.zhex` — the checks; `old-tests.zhex` — whether the tests of a change show that it works; `usage.zhex` — what it cost; `sources.zhex` — the owner's subscriptions, and how full each is; `asking.zhex` — asking a service with a key how full a plan is; `picking.zhex` — which of the owner's sources takes the next turn.
- `job.zhex` — tasks an agent hands out from a step; `pool.zhex` — many at once.
- `review.zhex` — a reviewer reads a change; `trying.zhex` — a trier uses it. Both work in a copy.
- `remote.zhex`, `doctor.zhex`, `install.zhex` — a task on another machine.

### 4. Agents and programs

- `ticket.zhex` — the command line of the ticket agent. `building.zhex` holds its steps, `crew.zhex` several tickets at a time, `answers.zhex` what the owner says about a built ticket, `board.zhex` the GitHub board, `land.zhex` the way to the base branch, `clean.zhex` the disk, `status.zhex` the list, `manual.zhex` the guide. They share `saved.zhex`, the one place that reads and writes a ticket's files, `project.zhex`, the project file, and `choose.zhex`, which project is meant.
- `lead.zhex` — from a goal to finished work, with `ticket` as a program.
- `look.zhex` — several questions about a whole project, and one list of what is so.
- `write.zhex` — from a sentence to a ticket another agent can build, with questions for the owner and a check for gaps.
- `reader.zhex` — reads what lands in a folder; the example to begin with. `example.zhex` — a scripted clerk. `reviewer.zhex` — a review by itself.
- `runner.zhex` — one task; `many.zhex` — several.

The programs you talk with, `harness` and `director`, are a project of their own, `zhex-harness`. It copies what it needs from here with `tools/parts.zhex`: a change of a module here reaches it when the parts are taken anew.

`tools/` holds small programs for work on files: `zhex-edit` changes texts in files, all or none (every file is made in memory first; a file that exists is written in place, so it keeps its mode, and is put back when a later write fails; a new file goes through a temporary file beside its target, so a failing write leaves no partial file there, and what stays behind, if anything does, is said), says at which lines and how many lines came and went, forgives a doubled opener, an edit ended early by the next one, and a `>>>>` standing where `====` belongs when another `>>>>` follows (each with a note), and matches old text that fits only with other indentation when it fits in one place, and keeps the file's indentation on lines the old text forgot it — or takes the new text's own instead — and takes a line the edit empties out whole (each with a note); its request comes on standard input or from the one file behind the command, `--check` prints the `would edit` lines and writes nothing, and a header with no edit behind it, or a word behind `====` or `>>>>`, is refused; it shows its form with `--help`, and writes every failure — the file, the line of the request and what is wrong, with nothing written — on standard output, where a log keeps it; `zhex-show` prints a definition by its name; `zhex-same` runs a program on every target and compares. They are not part of the layers.

`install.sh` compiles `ticket.zhex`, `lead.zhex`, `look.zhex`, `write.zhex` and the tools into `~/.local/bin` or the folder given, `test.sh` runs all checks, and `THIRD_PARTY.md` holds FreeHand's copyright and licence.
