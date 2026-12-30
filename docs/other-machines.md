# Other machines

Put `machine: workshop` in the task file. The value is a host name as `ssh` knows it: letters, digits, dots, hyphens and underscores, not starting with a hyphen, with an optional user before `@`. Without `machine`, nothing changes.

The task file at home is the one that counts. Before the claim, the runner connects once and checks the machine with `runner doctor`. If the runner is missing or has a different protocol version, git, the agent's command or the worktree is missing, or the machine cannot be reached, it names what is wrong and leaves the task untouched. Then one SSH connection carries the run.

The far side keeps its copy in `~/.zhex-agents/remote/<id>.md`, readable only by its owner, and runs `loop.zhex` on it. The task sent there has no `machine` field. The state after each change comes back at once, and this side writes only the runner's own fields into the task file, so an edit you make during the run is kept. If you change the status away from `building`, the run there stops at the next change of state.

The run uses your SSH configuration for names, keys and known hosts. It runs `ssh -T -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=yes`, so it never asks for a password and never accepts an unknown host key. Set `ZHEX_SSH` to use another program in place of `ssh`.

The runner and the doctor start from the owner's login shell, `bash -l` when it exists and `sh` otherwise, so the agent and `npx` are found where the owner has them. What the login prints goes to the log, not into the JSON.

If the connection breaks, or you stop the run at home, the run there stops with its agent, and the task stays `building`. The next run continues the session there. No service is installed and nothing keeps running.

## A machine needs

- The compiled runner at `~/.zhex-agents/bin/runner`, installed with `runner machine install <host>`.
- `git`.
- The command for the task's agent, or for `agent: zhex` `OPENROUTER_API_KEY` in the environment or `~/.zhex-agents/.env` there. This side never sends its key.
- The linked git worktree at `workdir`. Paths in the task are paths on that machine.
- `bwrap` for `agent: zhex` when `confine` is on, and for any agent when `check-confine` is on.

Compile the runner and send it:

```bash
zhex compile --target=native -o runner-native src/runner.zhex
./runner-native/runner-native machine install workshop
```

`runner machine install <host>` sends the running program itself when it is compiled, writes it beside `~/.zhex-agents/bin/runner`, moves it over, sets mode 700, and says what it did. Under `zhex run` it says to compile the runner first.

## Doctor

`runner doctor` prints as JSON what this machine has: the runner's version, git, bwrap, and each known agent's command and whether it is available. `runner doctor --machine <host>` shows it for another machine.

```bash
zhex run src/runner.zhex doctor
zhex run src/runner.zhex -- doctor --machine workshop
```

Under `zhex run`, put options that begin with two hyphens after `--`, as in the second command.
