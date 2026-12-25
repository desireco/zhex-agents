---
name: write-a-ticket
description: Turn a wish into a ticket another agent can build without asking. Use before handing work to a builder (ticket tell, lead, a subagent), when somebody says "make a ticket for this", or when a builder came back with the wrong thing.
---

# Write a ticket that can be built

The builder reads the ticket and nothing else you had in mind. What you leave open, it decides.

## Before you write

1. **See it yourself.** Run the thing that is wrong and keep what it printed. A ticket about something nobody ran is a guess.
2. **Read the code it touches**, far enough to name the files. If you cannot say where the change goes, you do not know yet how large it is.
3. **Decide what is open.** Take the choices you may take and write down why. Ask the owner only about the ones that are theirs: what users see, what costs money, what cannot be undone. Ask them all at once, each with your proposal.
4. **Cut it.** One ticket is one change that can land by itself. When two parts touch the same files, say which comes first.

## The ticket

- **Title:** what will be so, not what to do. "A review goes on after a refused permission."
- **Today:** what happens, with the command and its output.
- **Goal:** what will happen, with an example of the same kind. Give the exact words of messages and names.
- **Edges, decided:** empty, twice, missing, stopped in the middle, two at once, a name with a space.
- **What must not change.** The most forgotten part. Name the behaviour that is there and has to stay, and say that old tests are not changed.
- **Not here:** what the builder will be tempted to do as well.
- **Done when:** boxes that a command or a look can answer with yes or no. No box that only the owner can tick.

## How much plan

It depends on who builds.

| Builder | What it needs |
| --- | --- |
| Strong; works from a goal | Goal, edges, what must not change. Leave the way to it |
| Light; does what it is told | All of that, and a plan: the files and words to change, the steps in order, what each step leaves behind, and every test by its name with what goes in and what comes out |

With a goal alone a light builder went round in circles for six rounds. With a plan the same one built every part in order.

A plan has to be true. Try the parts it stands on, such as a word of the language or an option of a tool, before you write that they exist.

## Words a light builder takes literally

- Say "finish in this turn", or it stops after reading.
- Say what `blocked` is for: only what the owner alone can give or decide.
- Rules must not contradict each other. "Read only in your folder" and "the guide is in /opt/guide" stops it at once; name the exception.

## Tests

- Each test shows one thing, and fails without the change. Say so in the ticket, and look at it when the work comes back.
- Wait for an event, never for a time. A limit in seconds has to hold on a busy machine.
- Say which table of cases runs on every target.

## Before you hand it over

Read it once as somebody who knows nothing of today:

- Is there a sentence that can mean two things?
- Could the boxes all be ticked while the wish is not met? Then a box is missing.
- Can a check not pass, for a reason that is not the builder's? Take it out, or say what to report.

## When it comes back

Look at the change before its report. Try the edges of the ticket and one it does not name. When it is wrong, ask first what the ticket did not say: send that back, not only the fault.
