# Documenting the database from a read-only PostgreSQL MCP

The database is the contract several repositories share without declaring it. Documenting it gives table nodes that application files link to, so "what breaks if this column changes" can be answered.

## Rules

- **Metadata only.** Query the catalog (`information_schema`, `pg_catalog`). Never select rows from application tables, never record sample values, row contents or anything that could be customer data. Row counts from statistics (`pg_class.reltuples`) are fine as a size hint.
- **Read-only.** Run only `SELECT` against catalog views. If the MCP would allow anything else, do not use it for that.
- If the MCP is not available in this session, stop and say so; do not infer the schema from entity classes and present it as the real one.

## What to collect

Per schema (skip `pg_catalog`, `information_schema`, and extension/system schemas):

| Object | Source | Record |
|---|---|---|
| Tables, columns | `information_schema.columns` | name, type, nullable, default |
| Primary / unique keys, checks | `information_schema.table_constraints`, `key_column_usage`, `check_constraints` | columns, expression |
| Foreign keys | `table_constraints` + `key_column_usage` + `constraint_column_usage` | from → to, on delete/update |
| Indexes | `pg_indexes` | definition |
| Views, materialised views | `information_schema.views`, `pg_matviews` | definition summary, tables read |
| Functions / procedures | `information_schema.routines` | signature, language, tables touched |
| Triggers | `information_schema.triggers` | table, timing, event, function |
| Enums | `pg_type` + `pg_enum` | labels |
| Sequences, partitions | `information_schema.sequences`, `pg_inherits` | ownership, parent |

For a large schema, give each schema (or each ~40 tables) to a subagent.

## Output

```
database/
├── INDEX.md                       ← schemas, counts, Mermaid ER overview of the main tables
└── <schema>/
    ├── <table>.md
    ├── views/<view>.md
    └── routines/<routine>.md
```

Table document:

```markdown
---
kb_type: table
schema: customer
table: customer
summary: "One row per customer account; parent of addresses and orders."
documented_on: <date>
---
# customer.customer

> One row per customer account; parent of addresses and orders.

## Columns
| Column | Type | Null | Default | Notes |
|---|---|---|---|---|

## Keys and constraints
## Foreign keys
- `address.customer_id` → [customer.customer](../../database/customer/customer.md).`id` (on delete cascade)

## Indexes
## Triggers
## Used by
- used-by: [CustomerRepository](../../backend/customer-service/src/…/CustomerRepository.java.md) — read, write
_(one line per application file whose `data` frontmatter names this table; found by searching the knowledge base for `customer.customer`)_

## Human notes
```

Fill `## Used by` by searching file-document frontmatter for the table name, and list each file with its direction (read/write). Where an entity document names this table, also check that its fields line up with the columns and note mismatches under `## Notes` — a column the code does not know about, or a field with no column, is exactly what an architect needs to see before planning a change.

Triggers and routines that write to other tables are hidden data flows; link the tables they touch.
