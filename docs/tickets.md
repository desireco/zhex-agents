# Tickets

`ticket.zhex` takes a ticket, has one agent build it and another agent, or you, review it. It sends the findings back to the builder and leaves you a branch.

Build the one program with `./install.sh`. It compiles `ticket.zhex` to `ticket` in `~/.local/bin`, or in the folder you name:

```bash
./install.sh
```

`zhex run src/ticket.zhex …` also works. Under `zhex run`, put an option that starts with `--` after `--`:

```bash
zhex run src/ticket.zhex change 12 -- --file findings.md
```

The ticket agent needs `gh` signed in, `rsync`, `flock` and `realpath`.

## Project file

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

With several subscriptions, `builder` names them in order, and the work goes on with the next one when the first is used up ([sources](sources.md#use-them-in-turn)):

```markdown
---
repository: /work/app
base: main
worktrees: /work/app-tickets
builder: luna, nexus
trier: nexus, luna
reviewer: me
---
```

Give the project a short name and its own home folder:

```bash
ticket add zhex project.md
ticket projects
```

`ticket add <name> <file>` checks the file, which needs whole paths for `repository` and `worktrees`, and copies it to `~/.zhex-agents/projects/<name>.md`. Its home is `~/.zhex-agents/projects/<name>/`. A name is letters, digits, `-` and `_`. Then hand it tickets, by number or as a Markdown file:


```bash
ticket tell zhex 12
ticket tell notes/idea.md
ticket run
```

A ticket file is plain Markdown without settings on top. Its first line is the title, and all of it goes to the builder. The digits its name begins with are its number:

```markdown
# Greet people by name

The app says "Hello". It should say "Hello, Ana" when it knows the name.

The name is in `~/.app/name`. Without that file it says "Hello" as today.
```

The text of the project file is given to the builder for every ticket. The checks come only from `## Done when` in the project file. A check is one command, split at its spaces and run without a shell, so quotes and pipes count as text; put anything longer in a script. A `## Before landing` list in the project file runs after those, only when landing; a list like that in a ticket is part of its text and runs nothing.

| Field | Written by | Default | Meaning | Example |
| --- | --- | --- | --- | --- |
| repository | owner | required | The repository. | /work/app |
| base | owner | required | Where branches start. | main |
| worktrees | owner | required | Folder for worktrees. | /work/app-tickets |
| prepare | owner | none | One command, run once in each new worktree. | npm ci |
| builder | owner | required | An agent, command, or order of sources; a stuck one hands on. | codex |
| builder-model | owner | the agent's own | Model for the builder; zhex needs one. | gpt-6.2-astra |
| builder-thinking | owner | the agent's own | Thinking level for the builder. | high |
| builder-permissions | owner | refuse | refuse or allow-once. | allow-once |
| builder-max-cost | owner | none | Dollar limit across ticket rounds. | 0.50 |
| builder-max-plan | owner | none | Share of the plan, 1 to 100, at which the builder stops until there is room again. | 80 |
| builder-timeout | owner | 30 | Minutes allowed for one turn. | 30 |
| builder-step-limit | owner | 5 | Most turns in one go; at the limit the next run goes on. | 10 |
| builders | owner | 1 | Most tickets built at once, from 1 to 8. | 3 |
| reviewer | owner | required | A known agent, zhex, a whole command, or me. | me |
| reviewer-model | owner | the agent's own | Model for the reviewer; not with reviewer: me. | gpt-6.2-astra |
| reviewer-thinking | owner | the agent's own | Thinking level for the reviewer; not with reviewer: me. | medium |
| reviewer-max-cost | owner | none | Most dollars for the reviews of a ticket; not with reviewer: me. | 0.50 |
| reviewer-max-plan | owner | none | Share of the plan at which the reviewer stops; not with reviewer: me. | 80 |
| trier | owner | none | A known agent, zhex, or a whole command that tries a finished change as its user would; no default. | codex |
| trier-model | owner | the agent's own | Model for the trier; zhex needs one. | gpt-6.2-astra |
| trier-thinking | owner | the agent's own | Thinking level for the trier. | medium |
| trier-max-cost | owner | none | Most dollars for the tries of a ticket. | 0.50 |
| trier-max-plan | owner | none | Share of the plan at which the trier stops. | 80 |
| trier-auto | owner | no | yes tries every built ticket at the end of its build, before it waits for you; needs reviewer: me. | yes |
| test-file | owner | none | Test file pathspec. | test_*.py |
| test-command | owner | none | How a test file is run; {file} is its path. | sh {file} |
| rounds | owner | 3 | How often a change may be built and reviewed. | 3 |
| commit-subject | owner | {title} (#{number}) | First line of the commit; needs {number} and {title}. | {title} (#{number}) |
| land | owner | off | off refuses ticket land; push allows it. | push |
| land-close | owner | no | yes lets ticket land close a GitHub issue when every box is ticked. | yes |
| board | owner | none | A GitHub project board as <owner>/<number>; ticket board lists and ticket run takes its cards. | desireco/8 |
| tickets | owner | required with board | Repository whose issues the board links; a card from another repository is left alone. | desireco/zhex |
| board-label | owner | required with board | Label an issue needs, besides not being epic, for its card to be taken. | ready |
| board-from | owner | Ready | Board column whose cards ticket board may take. | Ready |
| board-working | owner | In Progress | Board column a card is moved to before its first build. | In Progress |
| board-done | owner | Done | Board column for a landed ticket whose issue is closed. | Done |
| board-open | owner | 2 | Most open tickets this project may have before it takes no more. | 2 |

A builder that ends three turns in a row with `continue` and changes nothing does not get on. With an order of sources the next one takes the ticket; otherwise, or when all of them did that, the ticket is blocked with `stuck: three turns without a change`. `ticket change` sends it back with your words.

A ticket that stops at a limit is not blocked: it stays where it is, `ticket` shows `stopped at a limit` with the reason and the time the window starts again, and `ticket run` goes on when there is room again. A builder that used its `builder-step-limit` turns, five without it, stops the same way, and the next `ticket run` goes on with the work as it is in the worktree. You can also finish such a ticket by hand: commit in its worktree and `ticket approve` takes the commit, checks first, as it does for a blocked one. When it was a check that kept failing, the ticket is blocked, as going on would not help. The review's own turns are written to the usage file, and their dollars count in what `ticket` shows.

## The board

A project may name a GitHub project board, so `ticket board` can show what would be taken:

```markdown
board: desireco/8
tickets: desireco/zhex
board-label: ready
board-from: Ready
```

`board` is the board as `<owner>/<number>`. `tickets` is required with `board` and names the repository whose issues the board links, as `<owner>/<repo>`. `board-label` is required with `board`, and a missing or empty one is refused: it names the label an issue needs, besides not being `epic`. `board-from` (Ready) is the column whose cards may be taken, `board-working` (In Progress) and `board-done` (Done) name the other columns, and `board-open` (2) is the most open tickets the project may have. Without `board` none of these settings is used: every other command behaves as it did, and `ticket board` says in one line that the project has no board.

`ticket board` changes nothing. It lists, in board order, the cards of `board-from` that would be taken, and for every other card in `board-from` why not. Archived cards are skipped. When the column has no card, it says so: `no card in Ready on desireco/8`. A card would be taken when

- only the board owner moved it to `board-from` — the owner part of `board`, matched without case. The last move of the card on this board counts, as the issue's own history tells it. Only the owner moves cards to `board-from`, and no agent may move a card there;
- its issue is open in `tickets`, and is from that repository, matched without case; a card from another repository is skipped and its number is never read as an issue here;
- its text was written by the owner, a member or a collaborator; another's text is named and left alone for the owner to rewrite;
- it has `board-label`, matched without case, and not `epic`;
- the project does not know the issue yet, also when it was told during a run; and
- the project has fewer open tickets — being built, blocked or waiting for the owner — than `board-open`.

The board is read through `ZHEX_GH`, in one GraphQL read per page. When `gh` refuses because the token has no project scope, the message says to run `gh auth refresh -s project`. A column named by `board-from`, `board-working` or `board-done` that the board's Status field does not have is refused by name.

With `board` set, `ticket run` takes cards itself. It takes the first card `ticket board` would take, tells its issue number as `ticket tell` does, runs the queue, and looks again, stopping when no card was taken. Cards are taken in board order, one at a time, and the open tickets are counted each time, so `board-open` holds. A ticket that came from the board has `tickets/<id>/board.json` with the id of its card, the column it was last put in, the issue number, and `said`, the hidden mark of the last comment on its issue. Telling comes first, so a stop at any point loses nothing: before its first build, in the ticket step, a ticket whose card is not in `board-working` is read again and moved there. When the owner has moved the card meanwhile so it is no longer in `board-from` and not already in `board-working`, the ticket is blocked with that reason and nothing is built. When GitHub refuses the move, the run ends with the reason, the ticket stays next, and the next run tries again. Without `board` nothing changes and no card is read or moved.

The whole way of a ticket from the board, in five lines:

1. You put a card in `board-from` (Ready).
2. `ticket run` takes it, moves the card to `board-working` (In Progress), and has the issue built.
3. When it waits for you, the issue says `Ready for review`.
4. You approve, and `ticket land` lands it; the issue says `Landed as <short>.`, and closes only with `land-close: yes` and every box ticked.
5. When it has landed and its issue is closed, by `ticket land` or by you, its card goes to `board-done` (Done), once. A card you have put somewhere else by then stays there.

A ticket that came from the board gets one fixed comment on its issue each time it comes to wait for the owner, is blocked, or has landed:

```text
Ready for review, round 2, branch ticket-12.
Blocked in round 2. See `ticket show 12`.
Landed as 4d7b6b8.
```

Nothing an agent wrote, no reason, path or file name goes into a comment. Each comment ends with a hidden mark such as `<!-- ticket 12 round 2 ready -->`. `board.tell-board` looks at every ticket of the project that has a `board.json`: where the ticket stands decides what should have been said last, and when `board.json` does not have it yet, the comment is written and then saved there. When the ticket has landed and its issue is closed, by `ticket land` or by you, it also puts the card in `board-done`, once; when the issue stays open, because a box is not ticked or `land-close` is no, the card stays. Before writing, the comments of the issue are looked through for that mark, and when it is there only `board.json` is written; nothing else in the comments is read. It is called when a run begins, after each step of a run, and at the end of `ticket land`, so what failed or was cut short is done by the next call. When GitHub refuses, one line goes to stderr and the work goes on. `ticket status` shows nothing new; `ticket show` says `not said on the ticket yet` when a comment is still to come.

When the project has a board and `tickets` names a repository, the issue of a ticket is read, commented on, and closed by `ticket land`, in that repository through `gh --repo`. Without a board `tickets` is not used.

## Named projects

A command may name its project as its first word: `ticket zhex show 12`. `tell` takes it as its first word too: `ticket tell zhex 12`.

Without a name, a command takes the only project with that ticket. Else it takes the project whose repository or worktrees hold the present folder. Else it takes the only project there is. When it is still open, it refuses and lists the choices with the command to type.

`PROJECT` and `--home` name one project file and home folder and turn named projects off. An existing home such as `~/.zhex-agents/ticket` is not moved. To make it a named project, copy its project file to `~/.zhex-agents/projects/<name>.md` and move `~/.zhex-agents/ticket` to `~/.zhex-agents/projects/<name>`.

## Status and runs

`ticket` alone and `ticket status` show every project's tickets, newest first, one line each: the project, the number, what happens now, the round when it is past the first, how long, the dollars when the agent reports them, and the title.

What happens now is `waiting to start`, `preparing`, `building`, `checking`, `in review`, `trying`, `waiting for you`, `blocked`, `done`, or `stopped` when the ticket is in the middle of its work and no run holds the folder. Finished tickets show for two days; `ticket status --all` shows the rest. A blocked ticket has its reason on a second line, cut to the width of the screen. `status` reads the files that are there, without a lock, so it answers while a run is going.

`ticket status --json` prints one JSON document for a caller that wants data: `version` is 1, and `tickets` has one entry per row with `project`, `id`, `number`, `state`, `round`, `cost`, `title`, `words`, `reason` and `since`. `cost` is decimal text or null and `since` is an instant or null; `--all` adds finished tickets.

`ticket --llm` prints one page for another agent, and `ticket --llm config`, `serve`, `json` and `files` print one longer page at a time. It needs no project or state and changes nothing; under `zhex run`, write `ticket ... llm`.

`ticket run` runs every project that has work, one after the other; `ticket run zhex` runs just that project. A ticket told while a run is going goes to `mail/` in the project's home, and the run takes it up before it looks for its next ticket, and every later run does too. `status` shows such a ticket as `waiting to start`. Nothing is lost or taken twice when a run is stopped in between.

A turn of the builder may take 30 minutes, or what `builder-timeout` says. When it takes longer, `run` goes on in the same conversation, up to three times in a row; then it stops, and the next `run` goes on. Cost and plan limits hold over all of it.

With `builders: 3`, up to three tickets build at once. Their checks run one after another. Each worker checks cost and plan limits before its turn, so up to three turns can end after a limit is reached. `ticket help` or `ticket -h` lists the commands. An unknown command prints the same list and exits 1.

A ticket keeps the instructions and checks it began with, saved with it at its first step. When the project file has other ones now, `run` and `show` say so in one line. `ticket change <number> --new-instructions "words"` takes the project's new instructions and checks into the same conversation; the words are sent as feedback. Settings such as the model, limits, rounds and permissions are read from the project file each time.

## What a ticket run does

The builder is told the runner's rules before your own: it may read and write only in its worktree, a shell command that goes elsewhere is refused, a refusal is not to be tried by another route, and how to report `blocked:`. A refusal the builder can work around goes back to it by itself, twice, before the owner is asked.

For each ticket it reads the text with `gh`, makes the branch `ticket-<number>` and a worktree from `base`, runs `prepare` there, and gives the builder the ticket with your instructions and checks. It commits what the builder left, and shows the whole change to the reviewer. Findings go back to the builder in the same conversation. When the reviewer agrees, the item is `done`; after `rounds` rounds without agreement it is `blocked` with the last findings. `show` shows the result: the branch, the last review, the files the commit adds, and the commands to look at the change.

The commit holds what the builder left and nothing else. Before the checks run, the runner notes what the worktree holds and keeps that with the job. A file that appears later, or a tracked file the builder had not changed, is left out of the commit and named in the report. A file the builder left that a check changed afterwards is committed as it is then. An untracked file a check makes is remembered with its contents for as long as the ticket is open, so every later round and every turn after a failed check leaves it out and names it in the report too. When the builder changes that file afterwards, it is the builder's and is committed. The report and `status` list the files the commit adds, so a stray file the builder itself added is seen.

- **It never merges, and never pushes or writes to a ticket except `ticket land` when the project allows it, and three fixed comments on a ticket that came from the board.** Merging is yours.
- **Stopped at any point, the next run goes on** and does not repeat a build, a review or a branch that was finished.
- **A branch or worktree of that name that it did not make is left alone**, and the item is `blocked`.
- **Each round costs a turn or more of the builder and, unless the reviewer is you, the reviewer.** Builder and reviewer have to be named, so that no account is used by default.
- Before a review the worktree is copied into the ticket's folder, large ignored folders included, and deleted after it. An owner review does not copy the worktree. A review stopped in the middle keeps its copy until the review is taken up again or answered, and then removes it.

An agent that is refused a permission, as builder, reviewer or trier, is told what was refused and goes on in the same conversation. The third refusal ends its work.

With `test-file` and `test-command` in the project file, the new and changed tests of a change run once more on the code as it was before. `ticket show` names, for you and for the builder or reviewer, the tests that pass there too, as they do not show that the change works; the ones that could not be tried; and old tests that were changed, as a builder may have changed one to make it pass. It is a remark and stops nothing.

```markdown
test-file: *.test.zhex
test-command: zhex test {file}
```

`test-file` is a git pathspec, or several with a space between them. A whole file counts as one test: it fails on the old code when one test in it does.

## Review it yourself

Set `reviewer: me` to review each change yourself. No reviewer agent is started and no account is used. `reviewer: me` takes no `reviewer-model`, `reviewer-thinking`, `reviewer-max-cost` or `reviewer-max-plan`; any of them is an error.

After the build is committed and its checks pass, the item is `waiting` and the run goes on with the next ticket. A run with only waiting items prints each with its `show` command and exits 0. `status` says which items wait and since when.

```bash
ticket show 12
ticket approve 12
ticket change 12 "missing case"
ticket change 12 --file findings.md
ticket run
```

`ticket run` may take `--builder <order>` and `--most <dollars>` before or after the project name. They apply to this run and are refused on other commands. The handed builder may be a source order, one source or one known agent; it cannot be a whole command. Project `builder-model`, `builder-thinking` and `builder-max-plan` do not apply to the handed builder. The smaller of `--most` and `builder-max-cost` applies to each ticket across all rounds. `builder-permissions`, `builder-timeout` and `builder-step-limit` still apply.

The commands take the number or the Markdown file name you gave `tell`, and the number in a file's name as well: `show 12` finds a ticket told as `notes/12.md`. When two tickets share a name or a number, the command is refused and lists them with their full words. An unknown one is refused and lists the tickets that wait.

`show` prints the branch, the worktree, the checks, the files the commit adds, the round, the findings of the round before, and `git diff <base>..<branch>` for the whole change. From the second round on it also prints the command for what changed since the last review.

`show` and `status` answer at once while a run is going: they only read files that are replaced whole. `approve` and `change` write the answer to the round's `result.json` first, which works during a run too. When no run holds the folder, they take the answer in at once. When one does, they say the answer is saved and that the next `run` takes it up. Only `change` for a `blocked` ticket has to wait for the run: it says so and changes nothing.

You can answer a ticket that waits, one that is blocked, one that a limit stopped with `ticket approve`, and one whose landing stopped.

`approve` says that the commit the branch is at now is good, prints it, and finishes the item as `done`. When that is not the commit that was built and checked, because you mended something yourself and committed it, the checks of the project run on it first. It is refused when a check fails, when a tracked file has a change that is not committed, or when a blocked ticket, or one a limit stopped, has no commit on its branch.

`change` sends the words, or the text of `--file <path>`, to the builder in its own conversation, and the next `run` builds the next round from the commit the branch is at now. A ticket that failed before its first build goes on at the step that failed. It does so past the last round too: `rounds` limits how often agents review each other, not you. A blocked ticket commits what the builder left in the worktree when it stopped before taking the words, so you do not have to commit it; a tracked change the builder did not leave is still refused. Files the checks made stay out of that commit and in the worktree. For any other ticket, a tracked file with a change that is not committed refuses it.

While a run is going, an answer for a waiting ticket is saved and the run takes it up; for the others, wait until it has ended. In particular, `change` for a blocked ticket is refused while a run is going; it says so and changes nothing. An answer for a round that was already answered is refused and changes nothing. Your answer is kept in the review folder's `result.json`, as an agent's is.

## Try it before you look

A finished change can be given to an agent that did not build it before you look at it. Name the trier in the project file; there is no default, so nothing runs unless you do:

```markdown
trier: codex
trier-model: some/model
```

`ticket try 12` hands a ticket that waits for you to that agent. It works in a copy of the worktree inside the ticket's own folder, with a home folder and a temporary folder of its own there, and its permission requests are refused, as a reviewer's are. It is told the ticket, the change, and a list of what to look for:

- What comes with the program: what it deletes or writes, and where, in the tests too; paths that lead out of the copy, through `..` and links; a stop at every step, and whether the next run goes on; limits that do not hold; what is said when something fails; and whether the guide (`--llm`) says what the program does.
- The list under `## Try` in the project file, for what this project had before.

It is told never to run anything that deletes or writes outside its folder, even where it expects a refusal; it reads the code for that instead. It is told to begin every command line with `export HOME=… TMPDIR=…;`, never to start a real agent and never to use the network or an account, and that its copy has no `.git`, so it makes a repository of its own where it needs one.

Its findings are kept with the ticket, and each names what was expected, what happened, the commands that show it, and how sure it is: `seen`, or only `read` in the code. A reply that found nothing says `nothing found` and lists what was tried. Every command under a finding marked `seen` is run once more by the program, each finding in a fresh copy of the worktree of its own, so one finding's commands cannot change what the next one sees. They run confined under `bwrap`, as checks can: no network; only the fresh copy, the try's `home` and its `tmp` can be written; the owner's hidden files and secret-named variables are out of reach; and `HOME` and `TMPDIR` are the try's. A command gets two minutes. When it does not end the same way, the finding is marked `not repeated`; without `bwrap` nothing runs and it is marked `not repeated: bwrap is not installed`.

`ticket show` lists the findings below the checks. `ticket change 12 --findings` sends them to the builder as the next round, and `ticket change 12 --findings 1,3` sends only those; the owner may ignore them. With `trier-auto: yes` the try happens by itself at the end of every build, before the ticket is shown as waiting — that needs `reviewer: me`, because only a ticket that waits for you is tried. When the trier cannot start, stops at a limit or fails, the ticket still goes on to wait for you, with one line that says the try failed and why, in `show` and `status`; only a stopped run stays at `trying` and goes on at the next run. A second `ticket try` in the same round gives the saved findings at once; after an answer that could not be read or a try that failed, it asks again, with the old answer put aside. The trier's turns go into the usage file and its dollars count in what `ticket` shows. It changes nothing in the branch and decides nothing.

## Landing a ticket

`ticket land <ticket>` takes an approved ticket to the base branch. It uses no model and runs fixed steps, saving `tickets/<id>/land.json` whole after each one. A run stopped at any point goes on at the next run and repeats nothing that finished. A damaged `land.json` is refused with its path and left as it was.

Landing is off by default. With `land: off` the command refuses, names the field and changes nothing. Only `land: push` allows it, and that needs a `base` that names a remote, such as `origin/main`; any other base is refused when the project file is read. `land-close: yes` also allows closing a GitHub issue; its default is `no`.

Git hooks of the repository are off here, as in all of the agent's git, so what a `pre-push` hook does belongs under `## Before landing`.

The steps are:

1. **Ready?** The ticket must be `done` (approved), the branch where it was approved, and the worktree clean. Otherwise it refuses and says which.
2. **On top of the base.** It fetches the remote and rebases the branch in its worktree. The commits of several rounds become one, with the message of the first. At a conflict it aborts the rebase, leaves the branch as it was, names the files, and stops with commands you can use.
3. **Checks.** It runs `## Done when`, then `## Before landing`, in the worktree. At a red check it stops, shows the command and the end of its output, and pushes nothing.
4. **Nothing moved.** It checks that the commit is the one checked and the worktree is clean, then fetches again. When the base moved it goes back to step 2, at most three times.
5. **Push.** It pushes exactly the checked commit to the branch of the base, never with force. When the push is refused because the base moved, it goes back to step 2 within the same three times.
6. **Really there?** It fetches and sees that the remote branch contains the commit. Only then is the ticket landed. A run stopped between the push and its saving finds this out here and does not push again.
7. **The ticket.** Only with `land-close: yes`, only for a GitHub issue, and only after step 6, it closes the issue with one comment naming the commit when every box in its text is ticked. When the project has a board and `tickets` names a repository, it reads and closes the issue there through `gh --repo`. When a box is open it leaves the issue open and lists the open boxes. It never ticks a box, and a closed issue gets nothing.
8. **Clean up.** It removes the worktree with `git worktree remove --force` only when no tracked file has a change and every untracked file is one the checks made and landing saved, and the branch only when its commit is in the remote base. When git refuses, or a file keeps the worktree, it says which; the ticket is still landed.

At the end of `ticket land`, a ticket that came from the board gets its `Landed as <short>.` comment and, when the issue was closed, its card goes to `board-done`, as described under The board.

A second `land` of a landed ticket says so, with the commit, and changes nothing. Two at the same time: the second refuses. `ticket` and `ticket show` say `landed <short commit>`, or at which step it stopped and why. It never changes your own checkout of the repository; at the end it prints the command that brings it up to date. `ticket --llm` lists `land` among what only the owner may start.

A check that leaves an untracked file behind does not stop landing: a file remembered from the ticket's checks is allowed at step 1, and files made by landing checks are saved in `land.json` at step 4. A change in a tracked file stops step 1 or step 4.

When landing stops, at a conflict, a red check or a file a check changed, you can mend it in either of two ways. Send it to the builder with `ticket change <ticket> <words>`: it is the next round, even past the last round, its base is set to the commit the branch really stands on, and `land.json` goes back to the beginning. Or fix it by hand in the worktree and commit, then `ticket approve <ticket>`: it approves the commit the branch is at now, when no tracked file has a change left, and says which commit it approved. Both start `ticket land` again at step 1. A `ticket land` that goes on after a stop checks the branch is at the commit it saved; when it is not, it stops and names both ways.

## Where files are

| Path | What it holds |
| --- | --- |
| `~/.zhex-agents/ticket/` | Home of the ticket agent when no named project is used: `state.json`, `state.lock`, `jobs/`, `tickets/`, `mail/`, `sessions/`. |
| `~/.zhex-agents/projects/<name>.md` | Copy of a named project file. |
| `~/.zhex-agents/projects/<name>/` | Home of a named project, with the same layout as `~/.zhex-agents/ticket/`. |
| `~/.zhex-agents/<agent>/` | Home of an agent program, such as `~/.zhex-agents/clerk/state.json`; served sessions are under `sessions/<id>/`. |
| `~/.zhex-agents/zhex-sessions/<id>/` | One `zhex` agent session: `context/transcript.json`, `outputs/`, `tmp/`, `last-good.json` and `meter.json`. |
| `~/.zhex-agents/chat/` | Chat conversations and their index. |
| `~/.zhex-agents/usage.jsonl` | One line per turn the runner ran, unless `ZHEX_USAGE_DIR` names another folder. |
| `~/.zhex-agents/remote/<id>.md` | Copy of a task on the machine it runs on. |
| `~/.zhex-agents/bin/runner` | The compiled runner on another machine. |

Inside a ticket home, `jobs/<item id>-<name>.md` holds each job, `tickets/<id>/` holds `issue.json`, `tree.json`, `progress.json`, `land.json`, `board.json`, `review-<round>/` and `try-<round>/`, and `mail/` holds what was told during a run. A ticket that came from the board has `board.json` with the card's `id`, the `column` it was last put in, its issue `number`, and `said`, the hidden mark of the last comment written or found on its issue. A `try-<round>/` folder holds `place/`, where the trier works, with its copy of the worktree (`files/`), its `home/` and its `tmp/`; `again/`, the fresh copies its commands ran in once more; and its `answer` and `findings.json`.

Each `zhex` session keeps its own build cache under its `tmp/` folder, in `~/.zhex-agents/zhex-sessions/<id>/tmp`; the conversation, the notes and the meter stay beside it. The cache is not shared: one session could then change what another one builds from. When a ticket is `done`, approved, the runner empties its sessions' `tmp/` folders; the conversation, the notes and the meter stay, so the session can still be continued. A ticket that waits or is blocked keeps everything, because it can still be continued.

## Cleaning up

`clean` lists what finished work still holds, with sizes, and removes it only with `--yes`:

```bash
ticket clean
ticket clean --yes
```

It looks at the ticket agent's own home folder and at the `zhex` sessions its jobs name. It removes the caches of done tickets, their review and try copies, and their worktrees whose branch is merged into `base` and holds no change of its own. A worktree is removed with `git worktree remove`, so a change saved after the list was made is not lost, and when git refuses, `clean` says why and goes on with the others.

A branch is merged when its commit is in `base`, or when its whole change is already there as after a squash; when in doubt it is not merged. It never touches work that is waiting or running, a branch that is not merged, or a folder it did not make. A folder that looks like one of its sessions but is not is listed as not its own and left alone; another agent's session id is left alone without a word.

Sizes come from `du`, which does not follow links, so a link that leads out is not counted and a link that goes round is safe. It takes `state.lock` without waiting and says so when a run is going. Only paths this program made, resolved with `realpath` and inside the folders it expects, are removed, and a symbolic link is removed itself, never followed.
