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

Every window has a limit of its own, so "the five hours may run out, the week may not" is `limit-5h: empty` and `limit-week: 80`. The first one that is reached closes the source until that window begins anew.

The text below is for you, and says what the source is good at.

## What is counted

From the usage file that every agent here writes: what you use yourself, outside of these agents, is seen only in a share that the service tells.

- **Dollars** are added up: a day begins at 00:00 UTC, a week on Monday, a month on the 1st, and `5h` is the last five hours. A turn whose cost was not told, as when it failed, is not in the sum.
- **A share** is what the service said last. It is `not known` when that is older than the window, or the window has begun anew since.

## Who tells how much is used

| By itself | Only to somebody with a key |
| --- | --- |
| Codex and Claude Code: the share of the plan. OpenCode with a provider that is paid by use, and Pi: dollars | OpenCode Go, Z.AI's coding plan, OpenRouter: the share, or the credit that is left |

Running agents needs no key, and we do not ask for one to look at a plan. For a source that tells nothing, `empty` and `limit-turns-day` work.
