# Engineering knowledge base — start here

A Markdown mirror of our repositories: one document per code file, every method explained and linked to what it calls and what calls it, joined into flows and across repositories. It is plain Markdown with standard links and Mermaid diagrams, so it reads on GitHub, in VS Code and in Obsidian, and can feed any graph viewer approved later. AI agents walk it instead of reading whole codebases.

- **Rules and formats:** [KB-CONTRACT](KB-CONTRACT.md)
- **System overview:** `global/SYSTEM-OVERVIEW.md` (once built)
- **Skills:** `.github/skills/` (GitHub Copilot) — the same folder is exposed to Claude Code as `.claude/skills/`

## Repositories

| Area | Repo | Index | Source commit | Audit | Reviewed by |
|---|---|---|---|---|---|
| | | | | | |

## Setup

1. Open a workspace containing **this folder** and **the source repo** you are working on (VS Code multi-root workspace, or start Claude Code in this folder and give it the repo path).
2. For the visual map, open `_viewer/index.html` in a browser (build or refresh it by saying "build the knowledge base map"; skill `kb-visualize`). It drills from the whole system down to a method, plays flows step by step, and answers "what does this affect". Nothing is installed and no server runs.
3. Or browse the Markdown wherever suits you: GitHub renders the links and Mermaid diagrams as is; so does VS Code's Markdown preview. For a graph view, open this folder as an Obsidian vault (filter with `-path:_kb` for code documents only, or `path:_kb/flows` to see flows as hubs).
4. If your tool does not pick up `.claude/skills` (it is a symlink, which Windows checkouts may not preserve), copy `.github/skills` to `.claude/skills`.

No software needs installing. Two optional helper scripts use only `bash` and `git` (Git Bash on Windows is enough); every skill describes what to do without them.

## Building the knowledge base (one repo at a time)

Start a **fresh session** for each run and say:

> Build the knowledge base for `<path to repo>` (area: backend | frontend | infrastructure).

`kb-build` works out the next stage from what is on disk, does a bounded amount of work with subagents, and tells you when to start the next session. Repeat "continue the KB build for `<repo>`" in new sessions until it reports the repo ready for review.

| Order | Stage | Skill | What happens |
|---|---|---|---|
| 1 | Map | `kb-map-repo` | Inventories files, creates the mirrored tree: a stub per code file and one `_directory.md` per directory with config or assets. No code is read. |
| 2 | Document | `kb-document-file` | One agent per file: description, data dependencies (input/output DTOs and BOs), every method in detail, calls, evidence. One agent per directory for its config and assets. |
| 3 | Resolve | `kb-link` | Checks every pointer, retries unresolved ones. |
| 4 | Flows | `kb-link` | One agent per entry point traces the flow end to end. |
| 5 | Backlinks | `kb-link` | Writes `called-by`, `used-by` and `flow` lines. |
| 6 | Audit | `kb-audit` | Fresh agents re-read source for a sample; measures precision and recall. |
| 7 | Repair | `kb-repair` | Fixes what the audit found; then audit again. |
| 8 | Overviews | `kb-overviews` | Repo index, navigation tables in every directory document, diagrams, onboarding tours. |
| 9 | Human review | you | A developer who knows the repo checks it and signs off. |
| 10 | Cross-repo | `kb-cross-repo` | Joins audited repos: APIs, events, shared tables, infrastructure, database. |

Run the audit again in a new session whenever you want more confidence: each run samples different files.

## Using the knowledge base for a ticket

| Step | Say | Skill | Produces |
|---|---|---|---|
| 1 | "Get context for ABC-123: …" | `kb-context` | `work/ABC-123/CONTEXT.md` — files, dependencies, impact assessment |
| 2 | "Grill me on ABC-123" | `kb-grill` | `work/ABC-123/DECISIONS.md` |
| 3 | "Write the spec" | `kb-to-spec` | `work/ABC-123/SPEC.md` |
| 4 | "Break it into tickets" | `kb-to-tickets` | `work/ABC-123/TICKETS.md` |
| 5 | "Implement the tickets" | `kb-implement` | code changes, tests, review, `IMPLEMENTATION.md` |
| 6 | you review and approve | — | — |
| 7 | "Approved — sync the KB" | `kb-sync` | documents updated to the approved code |

To see any of this as a picture, say "build the knowledge base map" and open `_viewer/index.html`.

Questions work at any time: "what breaks if I change `CustomerDTO`?", "which screens call this endpoint?", "explain the refund flow to someone who doesn't code".

## Ground rules

- The knowledge base describes **approved** code. It is updated only after a human approves a change.
- Anything a person knows that the code does not show goes under `## Human notes` in the relevant document. Agents never overwrite that section.
- Never put secrets, credentials or customer data in here.
