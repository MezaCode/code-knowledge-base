---
name: kb-map-repo
description: Maps one source repository into the knowledge base without reading any code - inventories every file, sorts them into code files, non-code files and exclusions, and creates the mirrored directory tree with one stub per code file, one _directory.md stub per directory that holds config or assets, and the repo manifest. Use this as the first step for any repo that is not yet in the knowledge base, when the user asks to "map", "inventory", "scaffold" or "create the skeleton" for a repo, or when re-mapping after files were added, moved or deleted.
---

# kb-map-repo

Creates the skeleton: a mirror of the source repo's directory tree with a stub for every document that must be written. This stage is deliberately mechanical. No model judgement decides which files exist or what kind they are, so the inventory is complete and repeatable, and later stages can trust that "no stubs left" means "everything documented".

Read `KB-CONTRACT.md` first (§2 has the mirror rule and the directory rule). This stage only lists files and writes inside the knowledge base; it never opens source files to understand them and never changes the source repo.

Each file in the repo lands in exactly one of three groups (details in `references/classification.md`):

| Group | What happens |
|---|---|
| **Code file** | gets its own stub at `<area>/<repo>/<path>.md` |
| **Non-code file** (config, build files, styles, docs, images, binaries) | listed in the `_directory.md` stub of the directory it sits in — that directory only |
| **Excluded** (dependencies, build output, lockfiles, minified/generated) | counted in the manifest, not documented |

## Step 1 — Create the stubs

**If a terminal with bash is available** (Linux, macOS, Git Bash on Windows), run the bundled script. It uses only bash and git, nothing to install:

```
bash <kb-root>/.github/skills/kb-map-repo/scripts/make-stubs.sh <source-repo> <kb-root> <area> [repo-name] [extra-excludes-file]
```

It lists tracked files, classifies them, creates the stubs, never overwrites an existing document, and prints a Markdown summary: counts, exclusions by reason, orphaned documents, and directory documents that do not yet mention a non-code file. It is safe to re-run at any time.

**If no terminal is available**, do the same by hand: list the repo's files with the file-listing tool one top-level directory at a time, classify each using `references/classification.md`, and create stubs with exactly this content.

Code file stub:

```markdown
---
kb_type: file
id: <area>/<repo>/<path relative to repo root>
area: <area>
repo: <repo>
source: <path relative to repo root>
source_lines: <line count if known, else 0>
kb_status: stub
---
```

Directory stub (`<dir>/_directory.md`, only for directories that directly contain non-code files):

```markdown
---
kb_type: directory
id: <area>/<repo>/<dir>
area: <area>
repo: <repo>
source: <dir, or . for the repo root>
kb_status: stub
---
## Non-code files to describe
- text: `application.yml`
- asset: `logo.png`
```

For a large repo, hand each top-level directory to a subagent so no single context holds the full listing.

## Step 2 — Review the classification with the user

Show the summary. Two things are worth a human glance, because the defaults can be wrong for a particular repo:

- **Exclusions** — a `build/` folder that holds hand-written scripts, or a generated client that people actually edit, should come back in. Repo-specific exclusion rules go in `<area>/<repo>/_kb/EXCLUDES.txt` (one extended regex per line); pass that file as the last argument and re-run.
- **Code versus non-code** — if a file kind that matters has landed in directory documents (or the reverse), say so; the rule lives in the script's `CODE_EXT`, `CODE_NAME` and `CODE_PATH` lines and in `references/classification.md`, and is changed there so every repo is mapped the same way.

## Step 3 — Write the manifest

Create `<area>/<repo>/_kb/MANIFEST.md`:

```markdown
---
kb_type: manifest
area: <area>
repo: <repo>
source_commit: <short sha>
mapped_on: <date>
---
# <repo> — manifest

## Counts
| | Files |
|---|---|
| In source repo | 1312 |
| Code files (one document each) | 986 |
| Non-code files | 118 |
| Directory documents | 41 |
| Excluded | 208 |

## Excluded
| Reason | Files | Example |
|---|---|---|
| dependency / build output | 131 | `dist/main.js` |

## Stages
| Stage | Status | Completed |
|---|---|---|
| Map | done | <date> |
| Document | pending | |
| Resolve links | pending | |
| Trace flows | pending | |
| Backlinks | pending | |
| Audit | pending | |
| Overviews | pending | |
| Human review | pending | |

## Run log
| Date | Stage | Done | Remaining | Problems |
|---|---|---|---|---|
```

## Step 4 — Check the mirror

Confirm that the number of code documents equals the number of code files, and report both. If they differ, find out why before handing over to the document stage; a wrong inventory poisons every later measure of coverage.

## Re-mapping an existing repo

Re-run step 1. New code files get stubs; existing documents are untouched. The script reports **orphans** (documents whose source file no longer exists) and **directory documents missing a non-code file** (a config file or image was added). Do not fix either here; report them and let `kb-sync` handle them, since other documents' links are affected.
