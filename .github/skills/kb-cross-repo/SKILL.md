---
name: kb-cross-repo
description: Connects the documented repositories to each other and to the database - matches frontend HTTP calls to backend endpoints, event publishers to subscribers, services to shared tables, and infrastructure to the services it deploys and configures, writing the global/ documents and cross-repository flows. Use this once two or more repos have passed audit, whenever a newly finished repo should be joined to the rest, when the user asks "which frontends use this API", "what talks to what", "connect the repos", "map the system", or wants the database documented from the read-only Postgres MCP.
---

# kb-cross-repo

Per-repo documents answer "what does this code do". This skill answers the question that causes the missed work items: "what else, in another repository, depends on it". It works almost entirely from frontmatter that the document stage already extracted, so it never needs to read 30 repositories of source.

Read `KB-CONTRACT.md` first. Links in `global/` documents use the same climb-to-root form as everywhere else (from `global/X.md` that is `../<area>/<repo>/…`), so that the backlinks search finds them. Only include repos whose latest audit is PASS; joining unverified documents spreads their errors into the global view.

## Step 1 — Harvest

Search frontmatter across `backend/`, `frontend/`, `infrastructure/` for each connection field and collect `value → document path` pairs. Do not open document bodies.

| Field | Gives you |
|---|---|
| `exposes` | endpoints, UI routes, jobs, infrastructure outputs each file offers |
| `calls_http` | outbound HTTP calls |
| `publishes` / `subscribes` | events, topics, queues |
| `data` | tables, buckets, collections and read/write direction |
| `config` | config keys and environment variables read or defined |

For a large knowledge base, give each repo's harvest to a subagent that returns a compact table; keep only those tables in your context.

## Step 2 — Match

- **HTTP:** match `calls_http` to `exposes` on method + path. Normalise before comparing: drop host and base-URL placeholders, treat `{id}`, `:id`, `${id}` as the same variable, ignore trailing slashes, and account for a gateway or context-path prefix when the infrastructure or config documents show one. Confidence: exact path + method → verified; matched only after stripping an unknown prefix, or via a generated client name → `(inferred)`; several candidates → list them all and mark ambiguous.
- **Events:** match `publishes` to `subscribes` on the exact name. Names built from config keys are matched through the `config` entries that define them; otherwise `(inferred)`.
- **Data:** group by table. A table written by one repo and read by another is a hidden contract — these are the edges people forget, so list every one.
- **Infrastructure:** match image names, service names, queue/topic/bucket/database names and config keys in infrastructure documents to the application files that use the same names.
- **Shared libraries:** internal artefacts named in build-file documents → which repos depend on which.

Then check the leftovers, because they are findings in their own right:
- a call with no matching endpoint → external system, undocumented repo, or dead code;
- an endpoint nobody calls → external consumers, or unused;
- a subscriber with no publisher, or the reverse.

When a match is uncertain and matters (shared DTO shape, an ambiguous path), open the two source files and settle it. That targeted read is the only source reading this skill does.

## Step 3 — Write `global/`

Each row links both ends at method level, so a reader can click from a screen to the endpoint that serves it.

- `global/REPOSITORIES.md` — every repo: area, one-line purpose (from its `_kb/INDEX.md`), source commit, audit status, link to its index.
- `global/API-CONTRACTS.md` — table: endpoint · provider method · consumer methods · request/response types on each side · confidence. Split into one file per provider repo (`global/api/<repo>.md`) when it passes ~300 rows.
- `global/EVENTS.md` — event/topic · publishers · subscribers · payload type.
- `global/DATA.md` — table · writers · readers · link to `database/…` document when it exists.
- `global/INFRASTRUCTURE.md` — service · deployed by · configured by · resources it uses.
- `global/DEPENDENCIES.md` — repo-to-repo edges of every kind, plus a Mermaid `graph LR` of the repos. This is the picture a manager opens first.
- `global/GAPS.md` — the leftovers from step 2 and every ambiguous match, as questions for a human.
- `global/flows/<name>.md` — cross-repository flows. For each UI route or screen whose calls matched an endpoint, chain the frontend flow document to the backend flow document (and on to event subscribers), with a short narrative, a Mermaid sequence diagram whose participants are repos/services, and the combined list of tables touched. Link the per-repo flow documents rather than repeating their steps.

Give every global document `kb_type: global`, a `summary`, the date, and the list of repos and commits it was built from.

## Step 4 — Refresh incoming pointers

Cross-repo links now exist in `global/`, so the documents they point at should show them. List the provider documents that gained consumers and have the `kb-link` backlinks mode re-run for them; its search covers the whole knowledge base, so `used-by` and `called-by` lines pick up consumers in other repos and in `global/`.

## Database (optional)

When a read-only PostgreSQL MCP is available and the user wants the schema documented, follow `references/database.md`. It produces `database/` documents that `global/DATA.md` and file documents link to.

## Re-running

The global documents are derived data. Regenerate them fully whenever a repo is added or re-audited rather than patching; record what changed since the last version at the bottom of `global/REPOSITORIES.md`.
