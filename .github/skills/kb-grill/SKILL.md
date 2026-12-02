---
name: kb-grill
description: Interviews the user about a ticket or proposed change until every decision is made, using the knowledge base's impact assessment to ask about the things people forget - other repos, shared tables, events, config, tests. Use this when the user says "grill me", wants a plan or design stress-tested, is about to architect or estimate a change, has a vague or thin Jira ticket, or asks "what am I missing" - and before writing a spec for any non-trivial change.
---

# kb-grill

Work reaches developers with holes in it because the person planning it could not hold thirty repositories in their head. The knowledge base can. This skill uses it to question the plan until the holes are found and decided, before anyone writes code.

## Before the first question

You need `work/<ticket-id>/CONTEXT.md`. If it does not exist, run `kb-context` for the ticket first. Read it — especially the impact assessment, open questions, and stale/uncertain sections. Do not interview from the ticket text alone; the value here is that your questions come from the actual system.

## How to interview

- **One question at a time.** Wait for the answer. A list of twelve questions gets twelve shallow answers.
- **Offer your recommended answer with each question**, and the evidence behind it, linked: "`CustomerStatus` is also read by the billing export ([BillingExport.run](…)). Should the new status be excluded from exports? I'd exclude it, because the export treats unknown statuses as active." The user can accept in a word, and a recommendation exposes your reasoning to correction.
- **If the knowledge base or the code can answer it, look it up instead of asking.** Ask people only for what only people know: intent, priorities, business rules, trade-offs.
- **Walk the decision tree in dependency order.** Settle what the change *is* before how it is stored, and how it is stored before how it is shown.
- **Push on vague answers.** "It should handle that" → how, where, and what happens when it fails?
- **Use the user's domain terms**, and when they use a word differently from the knowledge base, say so and settle which meaning is intended.

## What to cover

Every row of the impact assessment that is **confirmed**, **potential** or **unknown** needs a decision or an owner:

- confirmed → "this is affected; what should happen there?"
- potential → check it yourself first if you can; otherwise ask who knows
- unknown → agree how it will be found out and by whom before implementation starts

Then the questions tickets usually skip:

- What is explicitly **out of scope**?
- Existing data: migration, backfill, defaults for old rows?
- Rollout: feature flag, order of deployment across repos, backward compatibility while services are on different versions?
- Failure: what does the user see; what is retried; what is logged?
- Permissions: who may do this?
- How will we know it works — what is the acceptance test?

Stop when every branch has a decision, an explicit deferral, or a named owner. Do not pad with questions whose answers would not change the work.

## Record

Write `work/<ticket-id>/DECISIONS.md` as you go, not at the end — a long interview should survive a lost session:

```markdown
---
kb_type: decisions
ticket: ABC-123
updated: <date>
---
# Decisions: ABC-123

## Decided
| # | Question | Decision | Why | Evidence |
|---|---|---|---|---|

## Out of scope
## Deferred / owner assigned
| Item | Owner | Needed by |
|---|---|---|

## Assumptions
## Corrections to the knowledge base
(things the user said that contradict or add to KB documents — for kb-repair / Human notes)
```

Finish by reading back the decisions in a few lines and naming anything still open. The next step is `kb-to-spec`.
