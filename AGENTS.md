# zhex-agents: guide for agents

Programs that run coding agents, written in [Zhex](https://github.com/desireco/zhex). `README.md` says what there is, and `docs/developing.md` in which module what lives. Read both before the first change, then the modules the work touches.

## Zhex

- The whole language is at https://desireco.github.io/zhex/llms.txt. `zhex run <file>` and `zhex check <file>` check the whole program first; do what the hints say. `zhex errors <code>` explains an error.
- Format with `zhex fmt -w <file>` before you are done; the tests refuse a file that is not formatted.
- Write small programs for the shell in Zhex too, and change files with `zhex-edit`.

## How to work

- Tests first, in the `*.test.zhex` file beside the module, with the scripted agent and the small servers in `testdata/`. No test needs an account, a key or the network, starts a real agent, or reaches GitHub.
- `zhex test <file>.test.zhex` runs one file, with `-k <words>` for some of its tests. `./test.sh` runs everything in about three minutes: give it that time. It has to end with exit status 0; the number of tests that passed alone says nothing.
- Keep it small and in the style that is there: small words, plain names, a `##` comment that says what a public word is for. Look for one rule instead of many cases. Do what the ticket says and nothing beside it.
- A new module gets its line in `docs/developing.md`, in the layer it belongs to; it uses none of a later layer.
- State is written whole, through `basics.write` or `task.replace-file`. A program that is killed goes on at the next run and repeats nothing that is done, and a test shows it.
- Whatever a user can do stands in `README.md` or `docs/`, and in the page the program prints with `--llm`. Update both in the same change.

## Safety

- Never run or write anything that deletes a path outside a temporary folder made for the test, also when you expect it to be refused. That holds for `/`, `..` and variables that are set outside.
- Never print, log or commit a key. Keys are in `~/.zhex-agents/.env`.
- What an agent wrote never reaches a shell, a path or a git argument unchecked.

## Tickets

Tickets are issues of `desireco/zhex` with the label `agents`; the board has the columns Inbox, Ready, In Progress and Done. `zhex-board` works on both: `list`, `show <n>`, `card <n> <column>`, `tick <n> <words of a box>`, `new <title> <file> agents`, `close <n> <comment>`.

1. Take only what is in Ready, or what the owner asks for. No agent moves a card to Ready; new tickets go to Inbox.
2. Say your plan in a comment and move the card to In Progress before you begin.
3. There are no pull requests: commit in small, focused commits — one change of one kind in each; a ticket may be several — with short messages such as `feat: … (desireco/zhex#12)`. Read your own diff once before you push, and mend what you find. When everything passes and every box of the ticket is true, push to `main` and close it; the owner's yes of 2026-12-28 stands for every ticket, so do not ask first.
4. Tick the boxes that are true and close the ticket after the push, never before. What is not done goes back to Ready with a comment, by the owner.

## Zhex, where agents stumble

Seen in the logs, again and again. Write it right the first time:

- Lists are not joined with `+`: write `list.concat([a, b])`, which takes one list of lists. `list.append(xs, x)` changes `xs`.
- `catch` and `try` cannot stand inside `[… for …]`, in an argument of a record or in the one-line `if … then … else`. Bind the value on a line before, or use `map.get(m, key, fallback)`.
- `and`, `or`, `then`, `word`, `type`, `record`, `choice`, `flow`, `with`, `match`, `case`, `use`, `needs`, `in`, `is` are keywords and no names.
- The one-line form has no `elif`, and one inside another needs parentheses: `if a then b else (if c then d else e)`.
- An empty list or map needs its type: `let rows: List<Int> = []`, also as an argument. Types take `<…>`, never `[…]`.
- `range` stands only in `for` and in `[… for …]`. `print` and `+` take texts and whole numbers; for anything else `value.show(x)`.
- A name is defined once in a word, also in its branches. The third argument of `check.equal` is a text.
- A last line without a newline or a second blank line fails `zhex fmt --check`: run `zhex fmt -w <file>` before the tests.
- Change files with your edit tool or `zhex-edit`, not with Python; `zhex-edit --help` shows its form, and one call takes many edits in many files. Look a word up with `zhex doc std/<name>` or `grep` in llms.txt, not by trying.
