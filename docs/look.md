# Look

`look` looks over a whole project. It asks several questions, one after the other, and gives every finding to a second reader who is told not to believe it. You get one list, without doubles, worst first.

```bash
look tell /work/app
look run --step-limit 60
```

```text
1 done /work/app 9 of 14 findings are so: ~/.zhex-agents/look/looks/1/findings.md
```

Without a word from you it asks where work can be lost, what can reach further than it should, what a newcomer stumbles over, and what could go without anybody missing it. For questions of your own, write a file and tell that:

```markdown
---
repository: /work/app
---

# Old browsers
What does not work without the newest browser?

# Words
Which messages say something else than the documentation?
```

## What to know

- **It reads the last commit**, in a copy made anew for every reader. What is not committed is not seen, and nothing in the project changes.
- **Each question and each finding is one step.** A run makes 20 unless `--step-limit` says otherwise; run it again and it goes on.
- **What the second reader did not find to be so stands at the end of the list**, with the reason, in case you know better.
- **It decides nothing.** A finding becomes a ticket when you write one.

| Setting | Default | Meaning |
| --- | --- | --- |
| `LOOK` | opencode | The agent that reads; take a strong one. |
| `LOOK_MODEL`, `LOOK_THINKING` | the agent's own | Its model and thinking level. |
| `LOOK_MAX_COST` | 5.00 | Most dollars it may use, over all looks. Empty for an agent that reports no cost. |
