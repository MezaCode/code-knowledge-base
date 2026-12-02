---
name: kb-link
description: Connects documented files into a graph - checks and completes the links between methods, traces end-to-end flows from each entry point, and writes the incoming pointers (called-by, used-by, flow). Use this after file documents exist and the task is about relationships - when a kb-build worker is assigned a resolve, flow or backlinks unit, or the user says "link the docs", "add the pointers", "trace the flows", "map the call graph", "who calls this", or "fix the links" for a repo in the knowledge base.
---

# kb-link

File documents describe files in isolation. This skill joins them. It has three modes, always run in this order for a repo, each in its own pass with fresh workers:

1. **resolve** — settle every outgoing link in a batch of documents.
2. **flow** — trace one flow from one entry point and write its flow document.
3. **backlinks** — write the incoming pointers into a batch of documents.

The order matters: incoming pointers are derived by searching for outgoing links, so every outgoing link must be final first. And each mode edits a document only through that document's one owner, so parallel workers never write the same file.

Read `KB-CONTRACT.md` first (§3 links, §4 relationship lines). Your brief names the mode and your assignment.

---

## Mode: resolve

**Assignment:** one directory (up to 10 documents with `kb_status: documented`, including its `_directory.md`). You own those documents.

For each document:

1. **Check every link.** The target document must exist, the path must climb to the kb-root and descend by full path (contract §3), and for method links the target must contain that `###` heading. Search the target for the heading rather than reading it whole.
   - Target document is still a stub → leave the link; it is correct at file level.
   - Heading missing → look at the target's headings. If the method is there under another form (overload suffix, `Class-method`), fix the anchor. If it is inherited or generated (superclass, Lombok, Spring Data), link the file without an anchor and add `— inherited` or `— generated`. If it is simply not there, turn the line into `unresolved:` with what you found.
2. **Retry each `unresolved:` line.** You have the whole documented repo to search, which the original author did not:
   - search document `summary` and `**Defines:**` lines and headings for the type or function name;
   - interface with implementations → search for documents whose Defines line says `implements <Interface>`; one implementation → link it `· inferred`; several → link the interface and name the candidates in the note;
   - path aliases → look for the alias in the directory document that describes `tsconfig.json` or the build file;
   - config keys → find the `_directory.md` entry that defines the key and link `…/_directory.md#<heading>`;
   - still unknown → open the **source** of the calling file around the cited line, and at most the one or two candidate target sources, to settle it.
   - If it stays unresolved, leave it and say what was tried. A repo with a short, honest unresolved list is in better shape than one with confident wrong edges.
3. **Do not rewrite descriptions** or anything else. Resolve touches relationship lines and the Data dependencies table's links only.
4. Set `kb_status: resolved`.

Reply, one line per document: `<path> | resolved | <links ok> ok | <fixed> fixed | <still unresolved> unresolved`

---

## Mode: flow

**Before workers start, the orchestrator builds `_kb/FLOWS.md`** by searching the repo's documents for `entry_point: true` and reading only their `exposes`/`subscribes` frontmatter:

```markdown
---
kb_type: index
---
# Flows — <repo>
| Flow | Entry point | Trigger | File |
|---|---|---|---|
| get-customer | [CustomerController.getCustomer](../src/…/CustomerController.java.md#getCustomer) | GET /api/customers/{id} | [get-customer.md](flows/get-customer.md) |
```

One row per exposed endpoint, route, listener, job or command. Flow names are short kebab-case and unique. (`_kb/` documents may use short relative links to each other and into the repo; file and directory documents always use the climb-to-root form.)

**Assignment (worker):** one row. You write `_kb/flows/<file>` and nothing else. File documents are read-only to you.

1. Start at the entry-point method's section. Follow its `calls:` lines, opening only the relevant method section of each target document — not whole documents and not source.
2. Go depth-first until each branch ends at a leaf: a data access (`reads`/`writes`), an outbound `http` call, a `publishes` line, a library, or an `unresolved` line. Stop a branch at depth 12 or on a repeat (note the recursion).
3. Collect along the way: every method touched, the input and output types from each document's Data dependencies table, tables read and written, outbound calls, events, config keys.
4. When a link looks wrong, or a document is missing a call that must exist (a controller that returns data but calls nothing), check the source at the cited lines and record it under **Defects found**. Do not fix the file document; repair will.
5. Write the flow document. Every link in it uses the climb-to-root form, because backlinks are found by searching for the full target path.

```markdown
---
kb_type: flow
id: backend/customer-service/_kb/flows/get-customer
area: backend
repo: customer-service
flow: get-customer
trigger: "GET /api/customers/{id}"
summary: "Returns one customer's details to the caller, or 404 when the id is unknown."
kb_status: documented
source_commit: a8c91d2
data: ["customer.customer (read)"]
---
# Flow: get-customer

> Returns one customer's details to the caller, or 404 when the id is unknown.

## What happens
(a short narrative for someone who does not read code: who starts it, what the system does, what comes back, what can go wrong)

## Steps
1. [CustomerController.getCustomer](../../../../backend/customer-service/src/…/CustomerController.java.md#getCustomer) — receives the request, checks the id format
2. [CustomerService.getCustomer](../../../../backend/customer-service/src/…/CustomerService.java.md#getCustomer) — loads and maps the customer
   1. [CustomerRepository.findById](../../../../backend/customer-service/src/…/CustomerRepository.java.md#findById) — reads `customer.customer`
   2. [CustomerMapper.toDTO](../../../../backend/customer-service/src/…/CustomerMapper.java.md#toDTO)

## Diagram
(Mermaid `sequenceDiagram` of the steps; participants are classes or files, messages are the method names)

## Data carried
| Step | Input | Output |
|---|---|---|
| CustomerController.getCustomer | `Long id` | [CustomerDTO](../../../../backend/customer-service/src/…/CustomerDTO.java.md) |

## Touches
- reads: `customer.customer`
- config: `customer.cache.ttl`

## Unresolved along this flow
## Defects found
```

Every step is a link, so the flow document is the hub that ties its files together in any graph view, and a reader can go from the business action to each exact method. Mermaid renders on GitHub, in VS Code and in Obsidian with nothing installed, which makes these diagrams the visual layer that works on day one.

Reply: `<flow> | documented | <steps> steps | <unresolved> unresolved | <defects> defects`

---

## Mode: backlinks

**Assignment:** one directory (up to 10 documents with `kb_status: resolved`). You own those documents.

For each document `D` whose path from the kb-root is `P` (for example `backend/customer-service/src/service/CustomerService.java.md`):

1. Search the whole knowledge base (skipping `_viewer/`, which holds copies) for the text `P`. Every link to `D` contains it literally, because all links descend by full path. Search all areas and `global/`, not just this repo — that is what picks up callers in other repositories once they exist.
2. Sort the matching lines by what they are:
   - a `- calls:` line in another document with anchor `#m` → add under `D`'s unit `m`: `- called-by: [Caller.method](…#method)`. To learn which method the matching line belongs to, read upward from it to the nearest `###` heading; do not read the whole document.
   - a `- uses:` or `- depends-on:` line, or a Data dependencies table row → add under `D`'s `## Used by`: `- used-by: [File.method](…)` (with the method when the line or row shows it; note `— input` / `— output` for table rows).
   - a step in a flow document with anchor `#m` → add under `D`'s unit `m`: `- flow: [get-customer](…/_kb/flows/get-customer.md)`.
   - for a `_directory.md`: links to `#<config-file-heading>` → `- used-by:` lines under that file's entry.
3. **Replace** all existing `called-by:`, `flow:` and `used-by:` lines (and their placeholders) with what you found; they are derived data and must match the current outgoing links exactly.
4. A unit with no callers gets `- called-by: none found`. That is information: dead code, an entry point, or a caller in a repo not yet documented.
5. Add `called_by_count: <n>` to frontmatter (total incoming links). High counts mark the shared pieces that deserve the most care in audits and impact analysis.
6. Set `kb_status: linked`.

Reply, one line per document: `<path> | linked | <incoming> incoming`

---

## Re-running for specific documents

After a repair or a sync, outgoing links in a few documents change. The orchestrator then re-runs **backlinks** for the documents those links point at (old targets and new targets) by assigning those paths explicitly. Because incoming pointers are fully regenerated from a search, re-running is always safe.
