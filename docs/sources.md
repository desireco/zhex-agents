# Sources

A source is something agents think with: a subscription, a provider that is paid by use, or a model on your own machine. One file for each says who uses it and how far. `ticket sources` shows how full each one is:

```text
$ ticket sources
luna  codex  5h 17%  week 38% of 80%
nexus  opencode  day 12.40 of 20.00 dollars (62%)  month 88.10 of 200.00 dollars (44%)
local  zhex  no limit
```

A source that has reached a limit says so: `closed until 2026-12-26 00:00 UTC`.

**`ticket sources` only shows.** A builder order tells `ticket run` which source to use first; an empty source moves the work to the next one.

## The file

`~/.zhex-agents/sources/luna.md`; the name of the file is the name of the source:

```markdown
---
agent: codex
model: gpt-6-luna
thinking: medium
limit-5h: empty
limit-week: 80
---

Needs a detailed plan. Good for small, contained changes.
```

| Field | Default | Meaning |
| --- | --- | --- |
| `agent` | required | A known agent or a whole command, as `builder` in a project file. |
| `model`, `thinking` | the agent's own | Its model and thinking level. Turns are counted for this agent with exactly this model. |
| `limit-5h`, `limit-day`, `limit-week`, `limit-month` | `empty` | The most for this window: a share such as `80`, an amount such as `20.00 dollars`, or `empty`: until the service itself says no. |
| `limit-turns-day` | none | The most turns in 24 hours. |
| `ask` | none | The service to ask how full the plan is: `opencode-go` or `z-ai`. |
| `ask-key` | none | The name of the variable, or entry of `~/.zhex-agents/.env`, that holds the key; never the key itself. |

Every window has a limit of its own, so "the five hours may run out, the week may not" is `limit-5h: empty` and `limit-week: 80`. The first one that is reached closes the source until that window begins anew.

The text below is for you, and says what the source is good at.

## What is counted

From the usage file that every agent here writes: what you use yourself, outside of these agents, is seen only in a share that the service tells.

- **Dollars** are added up: a day begins at 00:00 UTC, a week on Monday, a month on the 1st, and `5h` is the last five hours. A turn whose cost was not told, as when it failed, is not in the sum.
- **A share** is what the service said last. It is `not known` when that is older than the window, or the window has begun anew since.

## Who tells how much is used

| Tells it by itself | Only with a key |
| --- | --- |
| Codex and Claude Code: the share of the plan. OpenCode with a provider paid by use, and Pi: dollars | OpenCode Go, Z.AI's coding plan, OpenRouter: the share or the credit that is left |

## Without a key

Running agents needs no key, and we do not ask for one to look at a plan. For a source that tells nothing, `empty` (the default) works until the service says no, `limit-turns-day` limits the turns in a day, and dollars work where the harness tells them. A share cannot be used as a limit for OpenCode Go or Z.AI's coding plan without a key.

## Asking with a key

This is off unless you switch it on. Add `ask: opencode-go` and `ask-key: OPENCODE_GO_KEY` (or `z-ai`) to a source file. `ask-key` is the name of a variable, never the key, read from the environment or `~/.zhex-agents/.env`. Both fields must be there together; without `ask`, nothing is asked and no key is looked for.

OpenCode Go is asked at `https://opencode.ai/inference/go/v1/usage` and Z.AI at `https://api.z.ai/api/monitor/usage/quota/limit`, over https, with no redirects. The key is never printed, logged, kept with a ticket, or put on a command line, and an agent that is started does not get the variables named by `ask-key`, except the agent of a source that needs its own key. When the variable is missing, the row names it and the source tells nothing. When the service does not answer, the last answer is used for at most an hour, then the source tells nothing.

## Use them in turn

Give an order of sources in the project file of `ticket`:

```markdown
builder: luna, nexus
```

`ticket run app --builder "luna, nexus"` hands that order to every ticket in this run, before the project's own builder. `--most 5.00` sets each ticket's maximum cost for all its rounds; the smaller project `builder-max-cost` still holds.

The first that has room builds. When it has reached a limit of its file, or its service says that nothing is left, the work goes on with the next one, and nobody has to be there:

```text
note: goes on with nexus; luna is closed until 2026-12-30 16:55 UTC
```

- **A ticket stays with its source** while that has room, so that a conversation is not left without need. The next ticket begins with the first of the order again.
- **It is looked at before each turn.** A turn that has begun is finished, so a source can go a little past its limit.
- **The next one begins a new conversation** in the same folder. It gets the whole ticket with the findings so far, and is told to look at the work that is there. `builder-max-cost` holds over all of them together.
- **Empty** is what Codex and Claude Code say with a code of their own, and what others say with words such as `usage limit reached`. Such a source is left alone for an hour. Any other error stops the ticket as before: a wrong key or a missing network does not send work to another source.
- **A source that does not get on hands over, too.** After three turns in a row that end with `continue` and change nothing in the worktree, the next one of the order takes this ticket and is told why; `ticket` is stopped with `stuck: three turns without a change` when all of them did that. The source takes the next ticket as ever, and a ticket that was sent back begins anew with everybody.
- **When none has room**, the ticket stays where it is and `ticket` says for each one why, and when there is room again. The next `ticket run` looks again.

A name can also be a known agent such as `opencode`, which has no limits then. The name of one source alone works too. `builder-model`, `builder-thinking` and `builder-max-plan` are refused beside sources, as they stand in their files. `trier` and `reviewer` take an order in the same way; for them it is looked at once, before they begin.

`ticket show` says `worked on by: luna, nexus` when more than one took part, and `ticket status --json` has the `source` in use.
