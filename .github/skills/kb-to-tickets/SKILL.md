---
name: kb-to-tickets
description: Breaks an approved spec into small, dependency-linked implementation tickets, each one self-contained with its files, knowledge-base pointers and acceptance criteria so a fresh agent or developer can pick it up cold. Use this when the user says "to tickets", "break this down", "split the spec into tasks/subtasks/stories", "create the Jira subtasks", or wants work prepared for parallel implementation by several agents or developers.
---

# kb-to-tickets

Turns `work/<ticket-id>/SPEC.md` into tickets that can be implemented independently, in parallel where the dependency graph allows. Each ticket must stand on its own, because whoever implements it — agent or person — starts with a clean context and should not need the whole spec, let alone the whole repo.

If the spec is missing or still `status: draft`, say so and ask whether to proceed.

## Slicing

- **Slice by behaviour, not by layer, where possible.** "Suspend a customer end to end behind a flag" is verifiable; "add the DTO fields" is not until three other tickets land.
- **Slice by repository where a change crosses repos** — one ticket never spans two repositories, because they are built, reviewed and deployed separately. Link the pair with a dependency and state the contract between them in both.
- **A ticket is small enough when** one agent can do it in one session: roughly up to five or six files and one coherent change. Split anything larger.
- **Contract-first tickets go early.** A ticket that fixes an API shape, event payload or migration unblocks parallel work on both sides of it.
- **Two tickets that can run in parallel must not edit the same file.** If they would, merge them or add a dependency between them. This is what makes parallel implementation safe.
- Every row in the spec's Changes tables and every numbered rule lands in exactly one ticket. Check this before finishing.

## Write `work/<ticket-id>/TICKETS.md`

```markdown
---
kb_type: tickets
ticket: ABC-123
created: <date>
---
# Tickets: ABC-123

## Dependency graph
(Mermaid `graph LR`; an edge A --> B means B needs A finished)

## Waves
| Wave | Tickets (can run in parallel) |
|---|---|
| 1 | T1, T2 |
| 2 | T3, T4 |

---
## T1 — <imperative title>
- **Repo:** customer-service
- **Depends on:** none
- **Status:** todo

**Goal:** one or two sentences: what is true when this is done.

**Files**
| File | Change |
|---|---|
| [CustomerService.java](…/CustomerService.java.md) | `updateStatus`: allow ACTIVE → SUSPENDED |

**Read first** (knowledge-base documents, with the reason)
- [CustomerStatus](…/CustomerStatus.java.md) — the enum being extended; note who uses it
- [flow: update-customer](…/_kb/flows/update-customer.md) — where this sits

**Contract** (only if this ticket provides or consumes one: exact shape)

**Acceptance criteria**
- [ ] spec rule 3: returns 400 `INVALID_STATUS` for transitions not in the table
- [ ] existing `CustomerServiceTest` cases still pass; new cases cover each new transition

**Out of scope for this ticket**
**Notes / traps** (from DECISIONS.md and Human notes in the documents)
```

"Read first" is the context budget for the implementer: list the three to eight documents that matter and why, rather than pointing at the whole context package.

## After writing

- Show the user the waves and the graph, and ask whether the slicing matches how the team wants to work.
- If the user wants these in Jira and a Jira tool is available in this session, offer to create them — after they have approved the list, never before. Otherwise the Markdown is the deliverable; it is written so each ticket section can be pasted into a tracker as is.

The next step is `kb-implement`.
