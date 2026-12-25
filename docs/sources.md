# Sources

A source is something agents think with: a subscription, a provider that is paid by use, or a model on your own machine. One file for each says who uses it and how far. `ticket sources` shows how full each one is:

```text
$ ticket sources
luna  codex  5h 17%  week 38% of 80%
nexus  opencode  day 12.40 of 20.00 dollars (62%)  month 88.10 of 200.00 dollars (44%)
local  zhex  no limit
```

A source that has reached a limit says so: `closed until 2026-12-26 00:00 UTC`.

**This only shows.** No agent is started differently yet, and nothing changes over by itself.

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
| `ask-key` | none | The name of the variable, or `.env` entry, that holds the key; never the key itself. |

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

This is off unless you switch it on. Add `ask: opencode-go` and `ask-key: OPENCODE_GO_KEY` (or `z-ai`) to a source file. `ask-key` is the name of a variable, never the key, read from the environment or the `.env` file that git ignores. Both fields must be there together; without `ask`, nothing is asked and no key is looked for.

OpenCode Go is asked at `https://opencode.ai/inference/go/v1/usage` and Z.AI at `https://api.z.ai/api/monitor/usage/quota/limit`, over https, with no redirects. The key is never printed, logged, kept with a ticket, or put on a command line, and an agent that is started does not get the variables named by `ask-key`, except the agent of a source that needs its own key. When the variable is missing, the row names it and the source tells nothing. When the service does not answer, the last answer is used for at most an hour, then the source tells nothing.
