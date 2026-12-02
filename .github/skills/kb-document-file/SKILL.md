---
name: kb-document-file
description: Writes one knowledge-base document from source - either a code file's document (file description, data dependencies table of the DTOs/BOs each method takes and returns, then every method explained in detail with the methods it calls) or a directory's _directory.md (the config files, images and other non-code files sitting directly in that directory and what links to them). Use this whenever a single KB document needs writing or rewriting - when a kb-build worker is assigned a stub, when the user says "document this file/folder for the KB" or "redo the doc for X", and when kb-repair or kb-sync need something re-documented. Works for any language or config format.
---

# kb-document-file

You turn **one source file** (or the non-code files of **one directory**) into **one document**. You have a clean context and a narrow job on purpose: read closely and describe accurately and in detail. Understanding the rest of the system is somebody else's job, done later with your document as input.

Read `KB-CONTRACT.md` first. §3 (links), §4 (relationship lines), §6 (code file document) and §7 (directory document) define the required output exactly.

## Inputs

Source repo path, KB root, area/repo, source commit, and your assignment. Your output document already exists as a stub. Its `kb_type` tells you which procedure applies: `file` → Part A, `directory` → Part B.

---

## Part A — a code file

1. **Read the whole source file.** For files over ~1500 lines read in consecutive chunks and keep a running list of units as you go, so nothing in the middle is skipped. Long files are where methods get lost.
2. **Read the matching section of `references/languages.md`.** It says what counts as a unit in this language, what an entry point looks like, and which relationships matter there. A Terraform file or a pipeline has no methods but has dependencies that break things just as badly.
3. **List every unit before writing any prose.** Names, signatures, line ranges. Count them. This inventory is what an auditor will compare against, and writing it first is what stops the description of method 3 from crowding out the existence of method 14.
4. **Describe each unit in detail.** This document may be all a reader ever sees of the method, so write enough that someone could predict its behaviour without opening the code:
   - what it is for, in domain terms;
   - what it does, step by step, in the order the code does it;
   - the conditions and branches that change the outcome, validations, and what happens on each failure (exception thrown, value returned, retry);
   - transactions, security checks, caching, and other behaviour attached by annotations or decorators;
   - anything surprising: side effects a caller would not expect, ordering requirements, hard-coded values.
   Do not restate the signature in words, and do not speculate about intent the code does not show.
5. **Record its relationships as relationship lines** (contract §4): `calls` to units in the same file and in other project files, `uses` for project types it touches, `reads`/`writes`, `http`, `publishes`/`subscribes`, `config`. One per line, with the line number.
6. **Fill the Data dependencies table**, one row per unit that takes or returns something: inputs and outputs, with project types (DTOs, BOs, entities, enums, interfaces) as links and everything else in backticks. This table sits above the methods because it is the first thing a planner needs: which data shapes flow through this file.
7. **Resolve cross-file targets from what this file tells you.** Imports, package declarations, relative paths and module references usually reveal a dependency's source path. The mirror rule then gives its document path. Confirm the target document exists (a file-existence check or one search by file name — mapping created a stub for every code file), then write the link in the form contract §3 requires: climb to the kb-root, then the full path.
   - Do **not** open other source files to work out behaviour. If a target cannot be pinned down from this file plus an existence check, write an `unresolved:` line with the raw expression. The link stage has the whole documented repo to resolve it with; you have one file, and a guess from here is how wrong edges get into the graph.
   - A call through an injected interface links to the interface's document, with `· inferred` when you cannot see which implementation is bound.
   - A config file is reached through its directory's document: `…/_directory.md#<file-name-with-dots-as-hyphens>`.
   - Things outside the repo (libraries, other services) are written as names in backticks, not links.
8. **Fill the frontmatter**: `language`, `role`, `summary`, `entry_point`, and the connection lists (`exposes`, `calls_http`, `publishes`, `subscribes`, `data`, `config`) where they apply. These lists are how this repo gets joined to the others without anyone re-reading source, so be literal: copy paths, topic names, table names and keys exactly as written, and include an entry even when part of it comes from a constant you cannot see (`"GET ${baseUrl}/customers/{id}"`).
9. **Write the document** over the stub. Keep `id`, `area`, `repo`, `source` as they are; set `kb_status: documented`, `source_commit`, `documented_on`. If the document already had content under `## Human notes`, keep it exactly.
10. **Check yourself before replying:** does the number of `###` unit headings (plus names grouped under `accessors`) equal your inventory count from step 3? Do unit headings use only letters, digits, `_` and `-`? Does every link start with the right number of `../` and point at a document you confirmed exists? Is every line number real?

### The file summary

The first reader may be a manager or a new hire, the second an agent deciding whether this file matters for a ticket. Say what the file is *for* in domain terms: "Decides whether a customer is eligible for a refund" beats "Service class with five public methods".

### Special cases

- **Pure data types (DTO, BO, entity, interface, enum):** list fields with types under `## Fields` instead of `## Methods` (link field types that are project types; keep any real methods under `## Methods`). Entities: record the mapped table in `data`. These documents are short, and they are the hubs everything else links to, so get the role right.
- **Tests:** summarise what behaviour is covered, link the file(s) under test with `depends-on` lines, and give one line per test case.
- **Empty or near-empty files** (`__init__.py`, barrel `index.ts`): a one-line summary, plus the re-exports as `depends-on` links if there are any. Still set `documented`.
- **Files you cannot make sense of** (unknown format, obfuscated): write what can be said, set `role: other`, and explain under `## Notes` — do not leave the stub, or the build will retry it forever.

---

## Part B — a directory document

Your stub lists the non-code files that sit directly in one directory, marked `text` or `asset`. Describe those files and only those. Never describe files from subdirectories, and never fold in similar files from elsewhere: each directory is documented by its own agent, and overlap creates two conflicting descriptions of the same thing.

1. **Text files** (configuration, build files, stylesheets, prose): read each one. Under `## Configuration files` (or `## Stylesheets`, `## Documents` as fits), write one `###` entry per file, headed by the file name with dots replaced by hyphens:
   - what the file controls and when it takes effect (profile, environment, build step);
   - its key groups or sections and what each governs — not every leaf;
   - relationship lines for where it leads: `config` for keys it defines, `http` for service addresses, `reads`/`writes` for datasources and buckets, `publishes`/`subscribes` for topics and queues, `depends-on` for files it includes or references (linked when they are code files in this repo).
   - **Never record values that could be secrets** — passwords, tokens, keys, connection strings with credentials. Write "value present, not recorded". When unsure, treat it as a secret.
   - For build files, name internal/shared libraries exactly: that is a dependency on another repository.
   The language guide's sections on application config, build files and CSS say what to look for.
2. **Assets** (images, fonts, binaries): do not open them. Under `## Assets`, one table row each: file name, what it is (from name, type, size), and **Referenced by** — search the source repo for the file name and link the documents of the code files that mention it. Searching the repo for a file name is the one case where you look beyond your own files. "none found" is a valid answer and worth recording.
3. Leave `## Code files` and `## Subdirectories` with their placeholders; the overview stage fills them.
4. Write the `summary`, set the `config` frontmatter list to the key groups defined here, set `kb_status: documented`, `source_commit`, `documented_on`. Preserve `## Human notes`.

---

## Reply

One line per assigned document, nothing else:

```
<document path> | documented | <units> units | <links> links | <unresolved> unresolved
```
