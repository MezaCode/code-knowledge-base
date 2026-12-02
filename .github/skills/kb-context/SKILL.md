---
name: kb-context
description: Retrieves from the knowledge base exactly the context a task needs and nothing more - walks the graph from a ticket or question to the relevant flows, files, methods, callers, types, tables, other repos and infrastructure, and produces a small evidence-backed context package with an impact assessment. Use this BEFORE planning or changing code in any repo covered by the knowledge base - whenever the user supplies a Jira ticket, describes a change, asks "what do I need to know to do X", "what breaks if I change Y", "where is Z handled", "who uses this endpoint/DTO/table", or asks how something works. Prefer this over reading or searching the source repository directly.
---

# kb-context

Agents get worse as their context grows, and reading a repository to find the ten files that matter is the fastest way to grow it. The knowledge base already holds the structure: this skill walks it and hands back a small, complete package. Small is the goal; complete is the constraint. A package that omits a downstream consumer is worse than a larger one that includes it.

Read `KB-CONTRACT.md` for the layout and link format.

## Two uses

- **Question** ("how does X work", "who calls Y", "what breaks if Z changes") → answer directly with links, following the walk below as far as the question needs. No files written.
- **Ticket or planned change** → write the context package to `work/<ticket-id>/CONTEXT.md`.

## The walk

Read the cheapest layer that can answer, and descend only where it points.

1. **Orient.** `global/SYSTEM-OVERVIEW.md` or `global/REPOSITORIES.md` if several repos might be involved; otherwise the repo's `_kb/INDEX.md`.
2. **Find seeds.** Turn the ticket into things to search for: domain nouns, endpoint paths, screen or route names, table and field names, event names, class names if given. Search `summary:` lines and the frontmatter connection fields first, then `_kb/FLOWS.md` and `_directory.md` documents (their Code files tables list every file in a directory with its summary, so one read chooses among many files). Seeds are the handful of flows, files and methods the change clearly touches. If the wording of the ticket matches nothing, try the domain synonyms the summaries use, and ask the user before guessing.
3. **Read the seed sections.** For a file document, read the frontmatter and the specific method sections, not the whole document.
4. **Expand along links — this is the step keyword search cannot do.** From each seed method or type:
   - **down:** `calls`, `uses`, `reads`/`writes`, `http`, `publishes`, `config` lines and the Data dependencies row — what it relies on;
   - **up:** `called-by`, `used-by` and `flow` lines — what relies on it. For a changed DTO, entity, table or endpoint, the upward direction is where forgotten work hides;
   - **across:** `global/API-CONTRACTS.md`, `EVENTS.md`, `DATA.md`, `INFRASTRUCTURE.md` for anything with `exposes`, `publishes`, `data` or `config` — consumers in other repositories, shared tables, deployment and configuration.
   Go two hops by default. Go further along a branch only when what is being changed carries through it (a field added to a DTO travels as far as that DTO travels). Stop a branch when the next hop is unaffected by the change, and note why.
5. **Tests.** Find test documents that link the affected files (search for the affected document's path in documents with `role: test`).
6. **Check freshness.** For each repo involved, compare its documents' `source_commit` with the repo's current HEAD. With a terminal: `git -C <repo> diff --name-only <source_commit>..HEAD` and intersect with the files in the package. Mark those documents stale in the package and read their **source** instead of trusting them. If no check is possible, say so.
7. **Confirm against source, narrowly.** Open source only for the files that will actually be edited, and for anything marked `(inferred)`, Unresolved or stale that the change depends on. Cite line numbers.

Keep a count of documents and source files opened; report it. If the walk is heading past ~40 documents, the seeds are too broad — narrow them or split the ticket, and tell the user.

## Impact checklist

Before writing, go through every area and give each a verdict. This table is what stops a plan from reaching a developer with a hole in it.

| Area | Ask |
|---|---|
| Backend logic | which services/validators interpret the thing being changed? |
| API contracts | which endpoints expose it; do request/response shapes change? |
| Frontend | which screens, forms, components and client models consume it? |
| Data | schema, migration, constraints, enums, existing rows, reports/views, triggers |
| Events / async | published or consumed events carrying it; scheduled jobs |
| Other services | callers and callees in other repos; shared libraries |
| Infrastructure / config | env vars, feature flags, deployment, queues, permissions |
| Security | authorisation rules, validation, data exposure |
| Tests | unit, integration, end-to-end that cover or must cover it |
| Operations | logging, monitoring, support tooling, documentation |

Verdicts: **confirmed** (evidence linked) · **potential** (plausible, needs a look — say what to check) · **none found** (say where you looked) · **unknown** (the knowledge base cannot tell — say what is missing). "None found" without saying where you looked is not acceptable; it is indistinguishable from not looking.

## The package — `work/<ticket-id>/CONTEXT.md`

```markdown
---
kb_type: context
ticket: ABC-123
created: <date>
repos: [customer-service, customer-portal]
---
# Context: ABC-123 — <title>

## The change, restated
## Current behaviour
(the relevant flow(s) in a few sentences, linked)

## Files to change
| File | Method(s) | Why | Evidence |
|---|---|---|---|
| [CustomerService.java](…/CustomerService.java.md) | `updateStatus` | adds the new status transition | source L88–L120 |

## Read before changing (not edited, but constrains the change)
| Document | Why it matters |
|---|---|

## Impact assessment
| Area | Verdict | Detail |
|---|---|---|

## Contracts and types involved
## Tests
## Stale or uncertain knowledge
## Open questions
## Retrieval footprint
Documents opened: 23 · Source files opened: 4
```

Every row says **why** it is included. An item you cannot justify does not belong; an item you are unsure about goes in with the doubt stated.

The package is the hand-off to `kb-grill`, `kb-to-spec` and implementers: they read it instead of repeating the walk. Finish by telling the user the verdict counts, the open questions, and anything stale.

## When the knowledge base does not cover something

If a repo is not documented, or its audit has not passed, say so at the top of the answer or package, fall back to targeted source search for that part only, and mark those findings as not KB-backed.
