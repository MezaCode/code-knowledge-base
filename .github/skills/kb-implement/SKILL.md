---
name: kb-implement
description: Implements a set of tickets in the source repositories using one subagent per ticket, wave by wave along the dependency graph, with tests and an independent review, then stops for human approval. Use this when the user says "implement the tickets", "implement this spec", "build it", "start the work on ABC-123", or wants planned work carried out by multiple agents in parallel. Does not update the knowledge base - that happens only after the human approves, via kb-sync.
---

# kb-implement

Carries out `work/<ticket-id>/TICKETS.md`. You coordinate; implementers do the editing, each with one ticket and a clean context. Unlike the build skills, this one **does** change source repositories — so confirm the branch with the user before the first edit, and never push or open a pull request unless asked.

## Before starting

1. Read `TICKETS.md` (waves, dependencies, statuses). Skim `SPEC.md` for the outcome and rollout order.
2. For each repo involved: check the working tree is clean and which branch is checked out; create or switch to a working branch as the user directs.
3. Find out how to build and test each repo (the repo's `_kb/INDEX.md` "How it is built", build-file documents, or ask). Run the existing tests once to get a baseline — a test that was already failing should not be blamed on a ticket.

## Run the waves

For each wave, in order, dispatch one implementer per ticket whose dependencies are done:

```
You are implementing one ticket. Work only on this ticket.
Knowledge base: <kb-root> (read KB-CONTRACT.md §3–§5 to understand the documents)
Ticket: section "<Tn — title>" of <kb-root>/work/<ticket-id>/TICKETS.md
Source repo: <path>        Branch: <branch>

1. Read the ticket, then its "Read first" documents — the relevant method sections, not whole files.
2. Read the source of the files you will change. The knowledge base tells you where to look
   and what depends on it; the source is the truth for what you edit.
3. Write or update tests for the acceptance criteria first where practical, then implement.
4. Follow the conventions visible in the surrounding code.
5. Run the tests for what you touched.
6. Do not edit files outside the ticket's list without saying so. Do not edit the knowledge base.
Reply: ticket id | done or blocked | files changed | tests run and result |
       anything that differs from the ticket | anything in the KB documents you found to be wrong
```

Tickets in one wave touch different files by construction, so they can run at once in the same working tree. If the environment supports isolated worktrees and the user prefers them, use those and merge at the end of the wave.

After each wave:

- Mark statuses in `TICKETS.md` (`done`, `blocked` with the reason).
- Run the repo's full build and tests. Fix integration breakage before starting the next wave, by sending it back to the implementer of the ticket concerned.
- Collect anything implementers reported as wrong in the knowledge base into `work/<ticket-id>/KB-CORRECTIONS.md`. Do not fix the knowledge base now.

A blocked ticket stops its dependants, not its siblings. Report blocks to the user as soon as they occur if they need a decision.

## Review

When all waves are done, dispatch a reviewer with a clean context — not one of the implementers:

```
Review the change on branch <branch> of <repo> against <kb-root>/work/<ticket-id>/SPEC.md.
Look at the diff (git diff <base>...<branch>). Check: every numbered rule in the spec is
implemented and tested; every row of the spec's Traceability section was dealt with; nothing
outside the spec changed; callers on the `called-by:` and `used-by:` lines in the KB documents of
changed methods and types still work with the new behaviour; conventions; error handling.
Reply with findings as: severity | file:line | problem | suggested fix.
```

The `called-by` / `used-by` check is where the knowledge base earns its keep during review: the diff shows what changed, the documents show who was relying on it.

Send real findings back to implementers, re-run tests, and repeat the review once.

## Stop for the human

Write `work/<ticket-id>/IMPLEMENTATION.md`: what was done per ticket, files changed per repo, test results (actual output summary, including anything failing or skipped), deviations from the spec, review findings and how each was resolved, what is left.

Then stop and ask the user to review. Say plainly that:

- nothing has been pushed (unless they asked);
- the knowledge base still describes the code **before** this change, on purpose — it is updated only from approved work;
- when they approve, `kb-sync` will bring the documents up to date.
