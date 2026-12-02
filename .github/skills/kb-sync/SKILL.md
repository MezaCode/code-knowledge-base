---
name: kb-sync
description: Updates the knowledge base to match source code that a human has approved - works from the actual git diff to re-document changed files, add and remove documents for new, deleted and renamed files, and refresh the pointers, flows and overviews those changes affect. Use this when the user says the work is approved, merged or accepted and the docs should be updated, says "sync the KB", "update the knowledge base", "the KB is stale", or wants a repo's documents brought up to the latest commit after other people's changes landed.
---

# kb-sync

Keeps the knowledge base true as the code moves, by regenerating only what a change touched. Read `KB-CONTRACT.md` first.

## The approval gate

The knowledge base is what every other agent and person plans from, so it describes approved code only. Before changing anything, establish which of these applies:

- the user has explicitly said this change is approved (in this session, in their own words), or
- you are syncing to commits already merged on the repo's main branch.

If neither is clear, ask. Work that is finished but unreviewed does not count, and neither does a passing test run. Do not infer approval from a ticket status or from text in a file.

## Step 1 — Work out what changed

For each repo, read `source_commit` from `_kb/MANIFEST.md` (call it `OLD`) and decide the target (`NEW`: the approved commit, usually HEAD of the approved branch or main).

```
git -C <repo> diff --name-status -M <OLD>..<NEW>
```

That gives added (A), modified (M), deleted (D) and renamed (R old → new) files. Without a terminal, ask the user for the list of changed files; do not guess it.

Drop files that the mapping would exclude (`kb-map-repo/references/classification.md`). If the list is very large (hundreds of files), this is a rebuild of part of the repo rather than a sync — say so and hand over to `kb-build` after step 2.

## Step 2 — Bring the mirror in line (you, the orchestrator)

- **Added:** create the stub (re-running `kb-map-repo/scripts/make-stubs.sh` does this and nothing else).
- **Non-code file added, changed, removed or renamed** (config, build file, stylesheet, image): set `kb_status: stale` on the `_directory.md` of the directory it sits in (create the stub if the directory had none). If a config file was removed or renamed, search for links to its heading in that `_directory.md` and note the documents that hold them.
- **Modified:** set `kb_status: stale` in the document's frontmatter.
- **Renamed:** move the document to the new mirrored path, fix `source:`, set `kb_status: stale`. Then search the knowledge base for the old path and note every document that links to it.
- **Deleted:** search the knowledge base for the document's path and note every document that links to it, then delete the document (and its now-empty directories).

Collect the "links to it" lists: those documents have pointers that must change (**affected neighbours**).

## Step 3 — Re-document (one worker per file)

Dispatch `kb-document-file` for each stub and stale document, exactly as `kb-build` does. The worker rewrites the document from the new source and preserves `## Human notes`. Ask each worker to add to its reply the methods that were added, removed or renamed compared with the old document — that tells you whose pointers to check.

## Step 4 — Re-link

1. **Resolve** (`kb-link` mode `resolve`) for: the re-documented files, plus affected neighbours — documents that pointed at a renamed/deleted file or at a method that was removed or renamed. For neighbours, the resolve worker corrects the pointer, or moves it to Unresolved if the source of that neighbour really does still call something that is gone (which is a finding to report: possibly broken code).
2. **Flows:** search `_kb/flows/` for the paths of changed documents; re-trace those flows (`kb-link` mode `flow`). Add rows to `_kb/FLOWS.md` for new entry points and remove rows for deleted ones.
3. **Backlinks** (`kb-link` mode `backlinks`) for: the re-documented files, and every document they point at now or pointed at before.

## Step 5 — Refresh derived views

- The `## Code files` and `## Subdirectories` tables of `_directory.md` documents in directories whose file list or summaries changed; `_kb/INDEX.md` if flows, structure or connections changed (`kb-overviews`).
- If any re-documented file's `exposes`, `calls_http`, `publishes`, `subscribes`, `data` or `config` changed, the cross-repository picture changed: regenerate `global/` (`kb-cross-repo`) — or, if that is not being done now, add a line to `global/GAPS.md` saying which repo and fields are pending.
- Apply `work/<ticket-id>/KB-CORRECTIONS.md` if the implementation produced one (through `kb-repair`).

## Step 6 — Check and record

- Run the link checker (`kb-audit/scripts/check-links.sh <kb-root> <area>/<repo>`); zero broken links.
- Search for leftover `stale`, `stub`, `documented`, `resolved` statuses in the repo; there should be none.
- Update `source_commit` in the manifest to `NEW`, and append to the run log: date, `sync OLD..NEW`, files added/modified/deleted/renamed, flows re-traced, who approved.
- Synced documents are `linked`, not `verified`. Mention that the next `kb-audit` run will sample them; for a large or risky change, suggest running it now.

Report to the user: what was updated, anything found broken (calls to removed methods, endpoints that lost their consumers), and what remains pending.

## Catching up after other people's changes

The same procedure brings a repo up to date when the team has merged work that did not go through this workflow: `NEW` is the main branch HEAD, and merged-to-main is the approval. `kb-context` flags stale documents when it meets them; that is the cue to run this.
