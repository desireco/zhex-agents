# Lead

`lead` takes a goal to finished work. It makes a plan, hands each step to [`ticket`](tickets.md), judges what comes back, sends it back or calls it ready, and remembers what was learned. You say yes to the plan, answer its questions, and approve and land every step.

## A goal from beginning to end

Write what you want in a file. `project` names one of `ticket`'s projects, which needs `land: push`:

```markdown
---
project: app
---

The app greets people by name, also after a restart.
```

```bash
lead tell goal.md
lead run
```

It plans and stops with a question:

```text
1 waiting /work/goal.md May this be worked on? Say yes, or what should be otherwise. You can also change the files in ~/.zhex-agents/lead/goals/1 first.
1. Remember the name (todo)
2. Greet by name (todo, after 1)
```

Each step is a file, `step-1.md` and so on: the text its builder will get. Change them as you like, delete the last ones to leave them out, then:

```bash
lead answer 1 yes
lead run --stay
```

Any other words are taken as what should be otherwise, and the plan is made again. From now on it works by itself. When a step is ready it says so, with the commands for you:

```text
step 1 is ready: ticket approve ~/.zhex-agents/lead/goals/1/step-1.md, then ticket land ~/.zhex-agents/lead/goals/1/step-1.md
```

When you have landed it, the next step begins. After the last one it asks itself whether the goal is reached, and adds steps when something is left; those need your yes again.

## What to know

- **`run` ends when it needs you; `run --stay` stays** and goes on as soon as you have answered, approved or landed. `lead status` shows where each goal stands.
- **Where a step stands is what `ticket` says.** `lead` keeps no account of its own, so you can use `ticket` on its steps as ever: send one back yourself, or land it.
- **A step you change before it is built is asked about again.** One that is being built is changed with `ticket change`.
- **You can change the goal** at any time; the next question holds the new words.
- **A question for you waits until nothing else can go on**, so other steps are not held up by it.
- **A builder may be sent back three times.** After that the leader can only call it ready or ask you; when you ask for another round, there is one.
- **What was learned, and what you answered,** goes into `goals/1/notes.md` and is told at every later question. You may correct it. `journal.md` beside `goals/` has one line for everything that happened, with the reason.
- **The leader reads a copy of the project**, made for one decision and gone after it. It is given no permission, and nothing it does there reaches the project.
- **It never approves, lands, pushes or writes to GitHub**, and nothing an agent writes can make it: the model picks one of a few decisions, and the program refuses the rest.
- **At most two steps are open at once**, waiting for you included. `max-open: 1` in the goal's head changes that.

## Which subscriptions, and how much

Two more lines in the goal's head are handed on to every step:

```markdown
---
project: app
builder: luna, nexus
most: 10.00 dollars
---
```

- **`builder`** is an [order of sources](sources.md#use-them-in-turn), used instead of the project's own builder. When the first is used up, the steps go on with the next one.
- **`most`** is what all steps together may cost. When it is used up, no further run is started and you are asked: raise `most` in the goal and answer `go on`, or answer `stop`. Steps that are built side by side each get what is left, so together they can go past it by what is under way. A subscription that tells no price counts as nothing here; the limits in its own file hold. The leader's own decisions are not in it either: `LEAD_MAX_COST` holds for them.

## The leader

Passing checks are not enough: the leader reads the whole change for what they do not show, and what the trier found when the project has one (`trier-auto: yes`). So take a strong model for it, and cheap ones for the builders.

| Setting | Default | Meaning |
| --- | --- | --- |
| `LEAD` | opencode | The agent that plans and judges. |
| `LEAD_MODEL`, `LEAD_THINKING` | the agent's own | Its model and thinking level. |
| `LEAD_MAX_COST` | 5.00 | Most dollars for planning and judging, over all goals. Empty for an agent that reports no cost. |

Builders and triers have their limits in the project file of `ticket`.
