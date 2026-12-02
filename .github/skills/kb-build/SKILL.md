---
name: kb-build
description: Orchestrates building the Markdown knowledge base for one source repository, stage by stage, using subagents. Use this whenever the user wants to build, generate, continue, resume or check progress on the knowledge base or "second brain" for a repo — e.g. "build the KB for customer-service", "document this repo into the knowledge base", "continue the KB run", "what's left on the frontend repo". Works out the current stage from disk, so it is also the right skill to start any fresh session on a partly built repo.
---

# kb-build

Builds the knowledge base for **one repository per run**. You are the orchestrator: you find pending work, hand small bounded pieces to subagents, and keep your own context small. You do not read source files or write file documents yourself.

Read `KB-CONTRACT.md` at the knowledge-base root before anything else.

## Inputs

- **Source repo path** — the repository to document. Ask if it is not obvious.
- **Area** — `backend`, `frontend` or `infrastructure`. Ask if unclear.
- **KB root** — the folder containing `KB-CONTRACT.md`.

## Work out the stage from disk

Never rely on memory of a previous session. Check in this order and run the first stage that has work:

| # | Condition on disk (inside `<area>/<repo>/`) | Stage | Skill the workers follow |
|---|---|---|---|
| 1 | no `_kb/MANIFEST.md` | Map | `kb-map-repo` (run it yourself) |
| 2 | any document with `kb_status: stub` | Document | `kb-document-file` |
| 3 | any `kb_status: documented` | Resolve links | `kb-link` mode `resolve` |
| 4 | `_kb/FLOWS.md` missing, or lists a flow with no file in `_kb/flows/` | Trace flows | `kb-link` mode `flow` |
| 5 | any `kb_status: resolved` | Backlinks | `kb-link` mode `backlinks` |
| 6 | any `kb_status: needs-repair` | Repair | `kb-repair` |
| 7 | no audit report, or the latest report says FAIL | Audit | `kb-audit` (run it yourself) |
| 8 | latest audit PASS, no `_kb/INDEX.md` | Overviews | `kb-overviews` |
| 9 | everything above done | Report complete; suggest human review, then `kb-cross-repo` |

Find statuses by searching frontmatter (e.g. search for the exact text `kb_status: stub` under the repo's KB directory and list matching files). Do not open the documents.

Stages 3–5 are separate on purpose: forward links must all be settled before anyone derives backlinks from them, and each pass touches a document only through that document's single owner.

## Dispatching workers

- **Document stage:** one source file per subagent. That is the point of the design — a worker that sees only one file cannot confuse it with another, and its context stays tiny. The one exception: files under ~40 lines in the same directory may be grouped, up to 5 per worker. A `_directory.md` stub is one unit of its own: one worker describes the non-code files of that one directory.
- **Resolve and backlinks stages:** one directory per subagent, at most 10 documents; split larger directories.
- **Flow stage:** one flow per subagent.
- **Repair stage:** one document per subagent.
- Run about 5 workers at a time. Raise it if the tool allows and results stay clean.
- If the environment has no subagent tool, do the work yourself strictly one unit at a time, and halve the run limit below.

Give each worker a brief like this — it has no other context:

```
You are a knowledge-base worker. Read <kb-root>/KB-CONTRACT.md, then read and follow
<kb-root>/.github/skills/<skill>/SKILL.md  [mode: <mode>].
Source repo: <absolute path>      KB root: <absolute path>
Area/repo: <area>/<repo>          Source commit: <short sha>
Your assignment: <file path(s) | directory | flow row>
Edit only the document(s) you are assigned. Reply with ONE line:
<path> | <new status> | <counts> | <anything the orchestrator must know>
```

Do not paste file contents, the contract, or earlier results into briefs. Workers read what they need.

## Run limit

Stop after about **60 worker dispatches** in one session, or sooner if your own context is filling up. Long orchestration sessions degrade exactly like long coding sessions, and the on-disk statuses make stopping free. Before stopping:

1. Append one row to the run log in `_kb/MANIFEST.md`: date, stage, units done, units remaining, problems.
2. Update the stage table in the manifest.
3. Tell the user what was done, what remains, and that a **new session** saying "continue the KB build for `<repo>`" will pick up where this left off.

## Failures

A worker that errors, replies with something other than the one-line format, or leaves its document in the old status is simply still pending; the next pass picks it up. If the same unit fails twice, record it in the run log under problems and move on — one awkward file must not block a repository.

## Finishing a stage

When a stage's condition no longer matches anything, verify with a fresh search rather than by counting replies, then move to the next stage if the run limit allows.

After the audit passes, the repo is ready for a developer to review. The knowledge base is trusted only after that human check; say so plainly in your final report and record the reviewer and date in the manifest when the user confirms it.
