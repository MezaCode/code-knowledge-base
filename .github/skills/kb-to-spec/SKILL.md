---
name: kb-to-spec
description: Turns a ticket's context package and decisions into an implementation specification grounded in the real code - what changes in which files and repos, contracts before and after, data changes, tests, and rollout order. Use this when the user says "write the spec", "to spec", "turn this into a spec/design/plan", or has finished a grilling session and wants the agreed change written down before it is split into tickets.
---

# kb-to-spec

Writes the specification for a change from what has already been established. It adds no new decisions: anything undecided goes back to the user, not into the spec as an assumption dressed up as a requirement.

## Inputs

- `work/<ticket-id>/CONTEXT.md` (from `kb-context`) — required. Run `kb-context` if missing.
- `work/<ticket-id>/DECISIONS.md` (from `kb-grill`) — strongly preferred. Without it, tell the user the spec will carry more open questions, and proceed only if they want that.

Read both. Open knowledge-base documents or source only to fill a specific gap, such as an exact signature.

## Write `work/<ticket-id>/SPEC.md`

```markdown
---
kb_type: spec
ticket: ABC-123
status: draft
created: <date>
repos: [customer-service, customer-portal]
---
# Spec: ABC-123 — <title>

## Problem
(what is wrong or missing today, for whom — two or three sentences)

## Outcome
(what is true when this is done, as observable behaviour)

## Out of scope

## Current behaviour
(short, linked to the flow documents)

## Changes
### <repo>
| File | Change | Notes |
|---|---|---|
| [CustomerService.java](…/CustomerService.java.md) | `updateStatus`: allow ACTIVE → SUSPENDED | must stay inside the existing transaction |
| (new) `src/…/SuspensionReason.java` | new enum | follows `CustomerStatus` conventions |

### <next repo>

## Contracts
(for each API, event or shared type that changes: before → after, who consumes it, compatibility)

## Data
(schema changes, migration, backfill, effect on existing rows)

## Behaviour and rules
(numbered, testable statements — each becomes an acceptance criterion)

## Error handling and edge cases
## Security and permissions
## Tests
(what must be covered at which level; existing tests to update, linked)

## Rollout
(order of deployment across repos, flags, backward-compatibility window, rollback)

## Risks and open questions
## Traceability
(each impact-assessment row marked confirmed/potential → the section of this spec that deals with it, or "accepted: no action" with the reason)
```

## What makes it good

- **Every impact row is accounted for.** The traceability section exists so nothing identified during context retrieval silently disappears between analysis and plan. A row with no home in the spec is the forgotten work item this whole system is meant to prevent.
- **Changes name files and methods**, linked to their documents, so an implementer starts in the right place with the right context.
- **Rules are testable.** "Handles invalid input gracefully" cannot be checked; "returns 400 with code `INVALID_STATUS` when the transition is not allowed" can.
- **Follow what is there.** Where the knowledge base shows an established pattern for the same kind of thing, the spec uses it, and says so.
- **Cross-repo ordering is explicit.** If the frontend needs the new endpoint, say which ships first and what keeps the other working in between.
- Keep prose short. The spec is read by implementing agents with limited context; the links carry the detail.

Finish by listing open questions for the user. When they approve, set `status: approved`. The next step is `kb-to-tickets`.
