# Knowledge Base Contract

Every skill that reads or writes this knowledge base follows this file. It exists so that hundreds of independent agents, each with a clean context, produce documents that fit together into one graph. If a skill and this contract disagree, the contract wins.

## 1. What this knowledge base is

A Markdown mirror of the organisation's repositories, kept in its own git repository. Every code file has exactly one document describing it; every method in that document points at the methods and types it uses and at the methods that use it. Those pointers are ordinary Markdown links written in a fixed, parseable form, so the same files serve four readers:

- an AI agent, which searches for the piece a ticket is about and walks a few linked documents instead of loading a repository;
- an architect asking "what does this change affect";
- a manager or new hire navigating visually from the system down to a method;
- any viewer the organisation approves later (GitHub, VS Code, Obsidian, or a graph tool), because nothing here depends on one tool's syntax.

Markdown is the only source of truth. No JSON, databases or indexes are stored here. The one exception is `_viewer/`, the local map built by `kb-visualize`: it is a copy derived from the Markdown, replaced whole on every build, never edited and never read by agents as a source.

## 2. Layout

```
<kb-root>/                         ← the git repository root
├── KB-CONTRACT.md                 ← this file
├── START-HERE.md
├── backend/<repo>/                ← one directory per backend repo
├── frontend/<repo>/               ← one directory per frontend repo
├── infrastructure/<repo>/         ← one directory per infrastructure repo
├── database/                      ← optional: schema docs from a read-only Postgres MCP
├── global/                        ← cross-repository documents
├── _viewer/                       ← derived: the local map page and its data (kb-visualize)
└── work/<ticket>/                 ← per-ticket context, decisions, spec, tickets
```

Inside `<area>/<repo>/`:

```
<repo>/
├── _kb/                           ← repo-level documents that mirror nothing
│   ├── MANIFEST.md                ← counts, exclusions, stage status, run log
│   ├── INDEX.md                   ← plain-English repo overview with diagrams
│   ├── FLOWS.md                   ← list of entry points / flows
│   ├── flows/<flow-name>.md       ← one document per traced flow
│   ├── tours/                     ← onboarding tours
│   └── audits/AUDIT-NNN.md
└── <same directories as the source repo>/
    ├── <FileName.ext>.md          ← one document per code file
    └── _directory.md              ← one document per directory
```

**The mirror rule.** The directory tree matches the source repo. Each **code file** has exactly one document at the same path with `.md` added: source `src/service/CustomerService.java` → `src/service/CustomerService.java.md`. Because of this rule the document path for any source file can be computed without searching, which is what lets agents link to files they have never opened.

**The directory rule.** Each directory has one `_directory.md`. It describes the **non-code files that sit directly in that directory** — configuration, build files, stylesheets, images, binaries, docs — and nothing from subdirectories or from other directories that happen to hold similar files. It also lists the directory's code documents and subdirectories for navigation. Non-code files never get documents of their own.

What counts as a code file is decided mechanically by the mapper (`kb-map-repo`), not by judgement.

## 3. Links

Standard Markdown links only, so they work on GitHub, in VS Code and in Obsidian alike:

```
[CustomerService](../../../../backend/customer-service/src/service/CustomerService.java.md)
[CustomerService.getCustomer](../../../../backend/customer-service/src/service/CustomerService.java.md#getCustomer)
[validateId](#validateId)                                   ← same document
```

- **Always climb to the kb-root, then write the full path down.** Count the folders between the kb-root and the document you are writing: that many `../`, followed by `<area>/<repo>/<source path>.md`. A document at `backend/customer-service/src/service/X.java.md` sits four folders deep, so every link out of it starts `../../../../`. Do this even for a file in the same folder. It needs no cleverness, and it means the target's full path appears as literal text in every link to it — which is how incoming links are found by a plain search.
- Encode spaces in paths as `%20`.
- Method links end in `#<heading>`, where the heading is the method's `###` heading exactly as written.
- **Headings that are link targets use only letters, digits, `_` and `-`**, and are unique within a document: `### getCustomer`; on a collision (overloads, several classes in one file) `### CustomerService-getCustomer` or `### getCustomer-Long-String`. Punctuation such as `.` or `()` is not allowed in these headings because tools disagree about how to turn it into an anchor.
- Write a link only when the target document exists. A pointer whose target cannot be established is written as an `unresolved:` line in plain text, never as a guessed link. A visibly missing pointer is useful; a wrong link silently misleads everyone downstream.

## 4. Relationship lines

Relationships are written one per line in a fixed form, so that people can read them and any tool can extract the graph without understanding prose:

```
- <type>: <target> · L<line> · inferred — optional note
```

`<target>` is a Markdown link when it is a document in this knowledge base, or a name in backticks when it is not (a table, a topic, a URL, a config key). `· L<line>`, `· inferred` and the note are optional, in that order.

| Type | Meaning | Written by |
|---|---|---|
| `calls` | this method invokes that method | document stage |
| `uses` | this method or file uses that project type (other than as input/output) | document stage |
| `depends-on` | file-level dependency: injected, imported, extended, included | document stage |
| `reads`, `writes` | table, collection, bucket, file | document stage |
| `http` | outbound HTTP call: `` `GET /api/customers/{id}` `` | document stage |
| `publishes`, `subscribes` | event, topic, queue | document stage |
| `config` | config key or environment variable read | document stage |
| `unresolved` | a call or reference whose target is not established; target is the raw expression | document stage |
| `called-by` | that method invokes this one | link stage |
| `used-by` | that file or method uses this file or type | link stage |
| `flow` | this method is a step in that flow | link stage |

Use only these types. A new kind of relationship is added here first, so that every agent and every tool learns it at once.

## 5. Evidence and confidence

The knowledge base is used to plan changes, so a reader must be able to tell fact from guess.

- Every statement about what code does comes from reading that code. Cite line numbers for methods (`L42–L58`) and on relationship lines (`· L47`).
- A relationship line with no tag is **verified**: it is visible in source and the target was resolved.
- Add `· inferred` when the target is deduced rather than seen: an injected interface with several implementations, reflection, string-built URLs, dynamic dispatch, convention-based wiring.
- Use `unresolved:` when you cannot tell where it goes.
- Business purpose that is not stated in code or comments is an inference; say "appears to".
- Never copy secrets, credentials, config values that could be secrets, or customer data into the knowledge base. Name the key, not its value.

## 6. Code file document

```markdown
---
kb_type: file
id: backend/customer-service/src/main/java/com/acme/customer/CustomerService.java
area: backend
repo: customer-service
source: src/main/java/com/acme/customer/CustomerService.java
source_lines: 214
language: java
role: service
summary: "Coordinates customer lookups and updates between the REST layer and the customer repository."
kb_status: documented
source_commit: a8c91d2
documented_on: 2026-12-01
entry_point: false
data: ["customer.customer (read, write)"]
config: ["customer.cache.ttl"]
---
# CustomerService.java

> Coordinates customer lookups and updates between the REST layer and the customer repository.

**Defines:** class `CustomerService` (Spring `@Service`)

## Depends on
- depends-on: [CustomerRepository](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/CustomerRepository.java.md) · L21 — constructor-injected
- depends-on: `org.springframework.transaction.annotation.Transactional`

## Data dependencies
| Method | Inputs | Outputs |
|---|---|---|
| [getCustomer](#getCustomer) | `Long` | [CustomerDTO](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/dto/CustomerDTO.java.md) |
| [updateCustomer](#updateCustomer) | `Long`, [UpdateCustomerDTO](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/dto/UpdateCustomerDTO.java.md) | [CustomerDTO](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/dto/CustomerDTO.java.md) |

## Methods

### getCustomer
`public CustomerDTO getCustomer(Long customerId)` · L42–L58

Loads a customer by id and maps it to the response DTO. Throws `CustomerNotFoundException` when no row exists.

- calls: [validateId](#validateId) · L43
- calls: [CustomerRepository.findById](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/CustomerRepository.java.md#findById) · L47
- calls: [CustomerMapper.toDTO](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/CustomerMapper.java.md#toDTO) · L55
- uses: [Customer](../../../../../../../../backend/customer-service/src/main/java/com/acme/customer/Customer.java.md)
- reads: `customer.customer`
- config: `customer.cache.ttl`
- unresolved: `auditHook.accept(customer)` · L56 — `auditHook` is a `Consumer` supplied at runtime
- flow: _(link stage)_
- called-by: _(link stage)_

## Used by
_(link stage)_

## Human notes
_(never overwritten by any agent)_
```

Rules:

- `id` is `<area>/<repo>/<source path>`. A method's id is `<id>#<heading>`. Ids never change unless the source file moves.
- `summary` in frontmatter and the `>` line are the same single sentence, readable by someone who does not write code. Agents, directory documents and diagrams reuse it, so this one line carries a lot of weight.
- **Data dependencies comes before the methods** and has one row per method that takes or returns anything: project types (DTOs, BOs, entities, enums, interfaces) as links, other types in backticks. It is the one place inputs and outputs are recorded.
- Document **every** method, function, constructor with logic, and equivalent unit. Trivial getters and setters may be grouped under one `### accessors` entry that lists their names.
- The unit section is `## Methods` for code. For other kinds of code file use the name the language guide gives (`## Functions`, `## Resources`, `## Jobs`, `## Statements`, `## Sections`); each unit has the same structure.
- Leave out relationship lines that have nothing to say. `flow:` and `called-by:` placeholders are replaced by the link stage.
- Library and framework calls are not listed, unless they are the point of the method (an HTTP call, a query, a publish), in which case they appear as `http`, `reads`, `writes`, `publishes` lines.
- `## Human notes` belongs to people. Agents preserve its content byte for byte when regenerating a document.

### Frontmatter fields

| Field | Meaning |
|---|---|
| `kb_type` | `file`, `directory`, `flow`, `index`, `manifest`, `audit`, `global`, `table` |
| `id` | stable identifier, see above |
| `area`, `repo`, `source` | where the source lives; `source` is relative to the repo root |
| `language` | lowercase language or format name |
| `role` | `controller`, `service`, `repository`, `dto`, `bo`, `entity`, `mapper`, `component`, `module`, `route`, `store`, `util`, `test`, `migration`, `schema`, `infra`, `pipeline`, `script`, `template`, `other` |
| `summary` | one sentence |
| `kb_status` | see §8 |
| `source_commit` | short commit of the source repo the document was written against |
| `entry_point` | `true` when something outside the repo or a framework can start execution here |
| `exposes` | what this file offers: `"GET /api/customers/{id}"`, `"route /customers/:id"`, `"cron 0 2 * * *"`, `"cli import-customers"`, `"output vpc_id"` |
| `calls_http` | outbound HTTP calls: `"GET /api/customers/{id}"`, plus the client or base-URL key when known |
| `publishes`, `subscribes` | event, topic or queue names |
| `data` | tables, collections, buckets: `"schema.table (read)"`, `"(write)"`, `"(read, write)"` |
| `config` | config keys or environment variables read or defined |

Omit list fields that are empty. These lists repeat, at file level, what the relationship lines say per method; they exist so that repositories can be joined to each other by a search over frontmatter without opening document bodies. Write HTTP entries as `METHOD /path/{var}` with as much of the path as the file reveals, and names exactly as they appear in source.

## 7. Directory document — `_directory.md`

```markdown
---
kb_type: directory
id: backend/customer-service/src/main/resources
area: backend
repo: customer-service
source: src/main/resources
summary: "Runtime settings for the customer service and its email templates' images."
kb_status: documented
source_commit: a8c91d2
config: ["spring.datasource", "customer.cache", "billing.client.base-url"]
---
# src/main/resources/

> Runtime settings for the customer service and its email templates' images.

## Configuration files
### application-yml
`application.yml` · 84 lines

Main Spring settings: datasource, cache lifetimes, and the address of the billing service.

- config: `spring.datasource.*` — connection to the customer database (values not recorded)
- config: `customer.cache.ttl`
- http: `billing.client.base-url` — where outbound billing calls go
- used-by: _(link stage)_

## Assets
| File | What it is | Referenced by |
|---|---|---|
| `logo.png` | company logo, 24 KB | [WelcomeEmail.html](../../../../../backend/customer-service/src/main/resources/templates/WelcomeEmail.html.md) |
| `legacy-banner.jpg` | banner image, 310 KB | none found |

## Code files
_(overview stage: one row per code document in this directory, with its summary)_

## Subdirectories
_(overview stage: one line per subdirectory, linking its `_directory.md`)_

## Human notes
```

- One `###` entry per configuration or build file, headed by the file name with every `.` replaced by `-` so that it is a valid link target (`application.yml` → `### application-yml`). Say what the file controls, list its key groups — not every leaf, and never values — and where they lead (`http`, `reads`, `writes`, `publishes`, `subscribes`, `config`, `depends-on` lines).
- Images, binaries and other assets: one table row each — what it is, and which code documents reference it. "none found" is a valid and useful answer.
- Stylesheets and prose documents: one `###` entry each with a sentence or two and their `depends-on` lines.
- A code document that depends on a config file links to `…/_directory.md#<heading>`.
- Only files directly in this directory. Never describe a subdirectory's files here.

## 8. Status lifecycle

`kb_status` in each document's frontmatter is the only progress tracker. There is no shared task list for agents to fight over; pending work is found by searching for a status.

| Status | Meaning | Set by |
|---|---|---|
| `stub` | placeholder created by mapping | kb-map-repo |
| `documented` | written from source | kb-document-file |
| `resolved` | every outgoing link checked, unresolved items retried | kb-link (resolve) |
| `linked` | incoming pointers (`called-by`, `used-by`, `flow`) written | kb-link (backlinks) |
| `verified` | independently checked against source and found correct | kb-audit |
| `needs-repair` | audit found defects, listed in `## Audit findings` | kb-audit |
| `stale` | source changed after `source_commit` | kb-sync, kb-context |

## 9. Ownership

- One agent owns one document at a time. An agent never edits a document it was not assigned, even to add a single line. Facts that live in one document but come from another (who calls me) are written by the owner of the receiving document, by searching for links that point at it.
- Only the orchestrating session edits `_kb/MANIFEST.md` and `_kb/FLOWS.md`.
- Agents never modify source repositories while building the knowledge base.
- Searches of the knowledge base skip `_viewer/` and `.git/`. `_viewer/data/` repeats every document's text, so a search that includes it returns every hit twice and reports copies as if they were documents.
- Workers reply to the orchestrator with one line. The work product is the file on disk, not the reply.

## 10. Clean contexts

Every run starts with no memory of earlier runs and works only from what is on disk: this contract, the manifest, document statuses. Write anything a later run needs into a file. Stop a run after a bounded amount of work and report what remains, rather than pushing one context until it degrades.
