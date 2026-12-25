# Developing

## Tests

The tests use a scripted agent, a scripted executor, and a stand-in chat server on `127.0.0.1`, so they need no outside network and no account or real key. They do need git, `ps`, `kill`, `stat`, `du`, `mktemp`, `ln`, `realpath`, `bwrap`, and `python3` for the terminal tests. The remote tests use a stand-in for `ssh` set with `ZHEX_SSH`, and also need `mkfifo` and `setsid`.

The runner and the harness build into one native binary:

```bash
zhex compile --target=native -o runner-native runner.zhex
```

`./test.sh` runs everything a change has to pass: the format, every test file, as many at a time as half the machine's processors and at least four, the examples in the comments, and the checks on these pages and their links. It ends with the number of tests that ran. `JOBS` changes how many files run at once, and `ZHEX=/path/to/zhex ./test.sh` names a `zhex` that is not on your PATH. One file alone:

```bash
zhex test loop.test.zhex
```

GitHub runs the same script on every push to `main`, every pull request, and once a day, with Zhex built from its `main` branch: the programs here need it, so a change there can break them.

To run the command tests against a compiled clerk, set `AGENT_BINARY` to the binary inside the output folder:

```bash
zhex compile --target=native -o clerk-native example.zhex
AGENT_BINARY=clerk-native/clerk-native zhex test agent.test.zhex
```

## How state is written

State is written whole, through `task.replace-file`, after every step. A program killed at any point goes on at the next run and repeats nothing that finished. `task.replace-file` writes the new contents to a `.next` file and moves it over the old one, so a reader sees the old file or the new one. Agent state uses a private file, syncs it, moves it into place and syncs the folder. Only one run holds a folder with a file lock; `status` and `show` take no lock because they only read whole files.

## Modules

Modules are siblings in one folder.

- `agent.zhex` — the state, events and commands for an agent. `example.zhex` runs a scripted clerk. `decide.zhex` gets one decision from a model, `watch.zhex` waits for something outside, `journal.zhex` keeps what happened, `budget.zhex` holds the limits of a whole agent, and `mail.zhex` keeps what the owner says during a run. `reader.zhex` uses all of them.
- `guide.zhex` — the `--llm` pages: the order, the character limits, and pages written from tables.
- `chat.zhex` — the terminal chat command and its worker.
- `screen.zhex` — the pure words that decide what the chat screen draws.
- `ticket.zhex` — the command line of the ticket agent. `building.zhex` holds its steps, from the worktree to the review; `answers.zhex` what the owner says about a built ticket; `land.zhex` takes an approved one to the base branch; `clean.zhex` frees the disk; `status.zhex` makes the status lines; `manual.zhex` the `--llm` pages. They share `saved.zhex`, the one place that reads and writes a ticket's files. `project.zhex` reads the project file, `choose.zhex` picks a named project, `checkout.zhex` makes branches and worktrees, `review.zhex` holds a review, and `trying.zhex` a try: an agent that did not build the ticket uses the finished change in a copy of the worktree. The queue, and what is told during a run, are the framework's.
- `install.sh` — compiles `ticket.zhex` and `lead.zhex` and moves them into `~/.local/bin` or the folder given.
- `lead.zhex` — from a goal to finished work, with `ticket` as a program.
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
- `basics.zhex` — where files go and how they are written, a command in words, `.env`, reading from a child program. `frontmatter.zhex` reads and changes the settings on top of a Markdown file, `money.zhex` counts dollars, `git.zhex` runs git safely.
- `THIRD_PARTY.md` — FreeHand's copyright and licence.
- `scripted.zhex` — the scripted executor for tests.
- `task.zhex` — reading and changing the task file.
- `remote.zhex` — both sides of a run on another machine.
- `doctor.zhex` — what a machine has, and the check before a remote run.
- `install.zhex` — sending the compiled runner to another machine.
- `test.sh` — runs the format check, every test file, the examples and the page checks.
