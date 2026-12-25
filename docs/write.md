# Write

`write` turns a sentence into a ticket another agent can build. It reads the project, asks you only about what is yours to decide, has a second reader look for gaps, and writes the ticket once.

```bash
write tell app "ticket board should say when nothing is waiting"
write run
write answer 1 "fine; and name the column"
write run
write post 1
```

```text
1 done app ticket board should … ~/.zhex-agents/write/tickets/1/ticket.md
  ticket tell app ~/.zhex-agents/write/tickets/1/ticket.md
```

`app` is one of [`ticket`](tickets.md)'s projects. The wish can also be the path of a Markdown file with a longer wish:

```bash
write tell app wish.md
```

## What it does

- **Reads a copy of the project's base**, made anew for each decision and gone after it. Nothing in the project changes, and the model is given no permission.
- **Asks you at most twice** about what only you can decide, such as what users see, what costs money or what cannot be undone. Each question comes with a proposal. Your answer goes into the next read.
- **Has a second reader check the ticket** as somebody who will build it and may not ask. Gaps go back to the first step once. If gaps remain, the ticket is written as it is and they stand at its end under `## Still open`.
- **Writes `tickets/<item>/ticket.md`** and prints the path and the command that hands it to `ticket`. The file is yours from then on: `write` does not write over it. Another `write tell app` begins a new item.
- **Ends as `blocked`** with the reason when the wish is already so or a ticket makes no sense.

## Posting an issue

`write post <item>` makes an issue of a done ticket in the project's `tickets` repository with `gh` and prints its address. Only you run it; no step of `write` calls it. It refuses an item that is not done, one that was posted already (and names the issue), and a project without `tickets`. It moves no card and sets no label.

## What to know

- **Each read and each check is one step.** A run makes 20 unless `--step-limit` says otherwise; run it again and it goes on.
- **What the second reader found to be open** stands under `## Still open` at the end of the ticket.
- **`write` changes no file of the project, gives no permission, and never posts an issue by itself.** It fetches, so that it reads the newest base.

| Setting | Default | Meaning |
| --- | --- | --- |
| `WRITE` | opencode | The agent that reads and writes; take a strong one. |
| `WRITE_MODEL`, `WRITE_THINKING` | the agent's own | Its model and thinking level. |
| `WRITE_MAX_COST` | 5.00 | Most dollars it may use, over all writes. Empty for an agent that reports no cost. |
