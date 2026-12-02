---
name: kb-repair
description: Fixes knowledge-base documents that an audit or a developer flagged as wrong - re-reads the source and corrects missing methods, wrong call pointers, wrong types, bad summaries and broken links, one document per worker. Use this whenever documents have kb_status needs-repair, an audit report lists defects, the user says "fix the KB doc for X", "this summary is wrong", "repair the audit findings", or a human reviewer has left corrections for a repo's documents.
---

# kb-repair

Corrects one document from its source (a code file's document, or a directory's `_directory.md` from the non-code files in that directory). Read `KB-CONTRACT.md` first.

**Assignment:** one document with `kb_status: needs-repair` (it has an `## Audit findings` section), or a document plus a correction the user described.

## Procedure

1. Read the findings, then read the **whole source file** again — not only the cited lines. A document that missed one method has usually been written from a skim, and the listed findings are a sample of what is wrong, not the full list.
2. Follow `kb-document-file` (its procedure and the language guide) to rebuild the unit inventory and compare it with the document. Fix everything that differs, whether or not the audit listed it.
3. For each corrected or added call pointer, confirm the target document and heading exist before writing the link, as in `kb-link` resolve. You may open target documents and, when needed, target source to settle a pointer.
4. Keep what was right. Do not reword accurate summaries; churn makes the next audit and every human review harder.
5. Preserve `## Human notes` exactly. If the correction came from a human reviewer, and it records knowledge that is not visible in the code (why something is done, a known trap), add it under `## Human notes` with the date rather than blending it into generated text, so that it survives future regeneration.
6. Remove the `## Audit findings` section. Set `kb_status: resolved`, update `source_commit`, add `repaired_on: <date>`. Leave the incoming-pointer lines (`called-by:`, `used-by:`, `flow:`) as they are; the backlinks pass regenerates them.

Status goes to `resolved`, not `verified`: a repaired document has not been independently checked, and the next audit should be free to sample it again.

## Reply

```
<path> | resolved | <fixes> fixes | relink: <comma-separated paths of documents whose incoming pointers change, or none>
```

`relink` lists every document a pointer was added to or removed from. The orchestrator re-runs `kb-link` backlinks for this document and for those, which is what keeps `called-by` lines truthful after a repair. If a flow passes through a method whose calls changed, add `flows: <flow names>` so those flow documents get re-traced.

## When repair is the wrong tool

If the findings say the document describes a different file, is mostly invented, or the source has changed a lot since `source_commit`, do not patch. Reset it — replace the body with a stub (keeping `## Human notes`), set `kb_status: stub` — and reply `<path> | stub | reset`, so the normal pipeline rebuilds it cleanly.
