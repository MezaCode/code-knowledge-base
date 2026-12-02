---
name: kb-overviews
description: Writes the human-facing layer of the knowledge base on top of the verified file documents - a plain-English repo index, one note per source directory, architecture and flow diagrams, a manager-level system overview, and guided onboarding tours for new hires. Use this after a repo passes audit, and whenever the user asks for a repo overview, an architecture summary, "explain this repo to my manager", an onboarding guide or tour, directory summaries, or diagrams built from the knowledge base.
---

# kb-overviews

The file documents are precise and far too many to read. This skill builds the layers above them so a person can start at "what does this system do" and click down to one method, and so an agent can pick the right ten documents without opening a thousand.

Read `KB-CONTRACT.md` first. Everything here is written from documents, not source — summaries, frontmatter and flow documents. If something needed is not in the documents, that is a gap to report, not a reason to go and read code.

## 1. Directory navigation — the `_directory.md` documents

Every directory gets a `_directory.md` (contract §7). The document stage already wrote the ones for directories holding config or assets; here you complete them all so the tree can be walked top-down.

Work bottom-up, one subagent per directory (group small sibling directories). The worker reads only the `summary`, `role` and `entry_point` frontmatter of the code documents in that directory and the `summary` of each child `_directory.md`, then:

- creates `_directory.md` if the directory has none (frontmatter as in contract §7, `kb_status: linked`);
- fills `## Code files`: a table of `File | Role | What it is for`, one row per code document, linked, the last cell being that document's `summary` copied as is;
- fills `## Subdirectories`: one line per child directory linking its `_directory.md` with its summary, plus a `**Parent:**` link under the title;
- writes or refreshes the directory's own `summary` so it covers the code as well as the config;
- leaves `## Configuration files`, `## Assets` and `## Human notes` untouched.

These tables are the main context-saving device for agents: one read lets an agent choose among forty files.

## 2. Repo index — `_kb/INDEX.md`

Written by you after the directory documents are complete, from: the top-level `_directory.md` documents, `_kb/FLOWS.md` and flow summaries, the build-file and config documents, and the manifest.

Sections, in this order, written for someone who does not read code:

1. **What this repository is for** — three or four sentences in business terms.
2. **How it is built** — language, framework, how it runs (from build, Docker and pipeline documents).
3. **Architecture** — the layers or modules and how a request moves through them, with a Mermaid `graph TD` of the main parts (10–15 nodes at most; a diagram of everything explains nothing).
4. **Main flows** — table of flows with trigger and one-line summary, linked.
5. **Talks to** — other services, databases, queues (from frontmatter connection fields), linked to `global/` documents when they exist.
6. **Directory map** — links to the top-level `_directory.md` documents.
7. **Where to start reading** — five to ten documents that explain the most.
8. **Status** — source commit, audit verdict and date, human reviewer.

Frontmatter: `kb_type: index`, `summary`, `source_commit`.

## 3. System overview — `START-HERE.md` and `global/SYSTEM-OVERVIEW.md`

When several repos are indexed (and ideally after `kb-cross-repo`), write `global/SYSTEM-OVERVIEW.md` for a manager: what the system does as a whole, the business capabilities and which repos provide each, a Mermaid diagram of repos and their connections, and a table of repo · purpose · owner (leave owner blank for a human to fill) · status. No class names. Update the repo table in `START-HERE.md` to link each repo index.

Test of success: someone who never opens code can answer "which parts are involved when a customer does X" from this page and one click.

## 4. Onboarding tours — `_kb/tours/<name>.md`

A tour is an ordered reading path with a reason for each stop. Build two or three per repo:

- **first-day** — index → the two most representative flows → the documents on those flows, in execution order.
- **request-lifecycle** — one full flow, step by step, each stop linking the method and saying what to notice there.
- one for whatever is distinctive (the data model, the deployment path, the state store).

Each stop: link, two sentences on what it is and why it matters, and "next". Keep a tour to 8–15 stops. Tours are generated only from audited documents; a tour through wrong documentation teaches the wrong system with great confidence.

## 5. Answering "explain X to a non-coder" on demand

When the user asks for an explanation rather than a build step, use the same sources top-down — system overview → repo index → flow → file summaries — and stop at the level that answers the question. Lead with what it does for the business, then which parts are involved, with links. Mention uncertainty the documents record (`(inferred)`, Unresolved, stale status) in plain words.

## Keeping it honest

- Diagrams show only relationships that exist as links in the documents.
- Regenerate rather than patch when the underlying documents change; these are derived views.
- Preserve any `## Human notes` section in files you regenerate.
