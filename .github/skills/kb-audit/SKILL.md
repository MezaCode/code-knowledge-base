---
name: kb-audit
description: Independently verifies a repo's knowledge-base documents against the real source code and measures accuracy - structural checks across the whole repo plus a from-scratch re-read of a sample of files, producing precision/recall numbers, a PASS/FAIL verdict and a defect list. Use this whenever the user wants to verify, audit, check, validate, measure or "run it again to increase accuracy" on a documented repo, asks "how accurate is the KB", wants broken links found, or when kb-build reaches the audit stage. Always run it in a fresh session, never in the one that wrote the documents.
---

# kb-audit

The documents were written by agents. This skill finds out how right they are, with numbers, so that "90% accurate" is something measured rather than hoped for. Each audit run samples different files, so repeated runs both raise the verified share of the repo and tighten the estimate.

Read `KB-CONTRACT.md` first. Run this in a session that did not write the documents: an auditor who remembers writing something reads what they meant, not what is there.

## Part 1 — Structural checks (whole repo, cheap)

1. **Mirror:** eligible count in `_kb/MANIFEST.md` equals the number of `.md` files outside `_kb/`. With a terminal, re-run `kb-map-repo/scripts/make-stubs.sh` — it creates nothing if the mirror is complete and reports new files and orphans.
2. **No leftovers:** search for `kb_status: stub`, `documented` and `resolved`. Any hit means an earlier stage is unfinished; stop and report that instead of auditing.
3. **Links:** with a terminal run

   ```
   bash <kb-root>/.github/skills/kb-audit/scripts/check-links.sh <kb-root> <area>/<repo>
   ```

   It lists every link whose target file or heading does not exist. Without a terminal, assign subagents one directory each to check links by existence search. The target is zero broken links.
4. **Frontmatter:** search for documents missing `summary:` or `source_commit:`.

## Part 2 — Sampled verification against source

### Choose the sample

About 30 files per run (more for a large repo if the user wants a tighter number), excluding documents already `verified`:

- **One third high-risk:** `entry_point: true` files and the documents with the highest `called_by_count`. Errors here spread furthest.
- **Two thirds spread evenly:** list the remaining unverified documents (code documents and `_directory.md` alike) in path order and take every k-th one, starting at an offset equal to this audit's number, so successive audits land on different files. Do not hand-pick; hand-picked samples flatter the result.

### Dispatch one auditor per file

Each auditor gets a fresh context and this brief:

```
You are an independent auditor. Read <kb-root>/KB-CONTRACT.md and the "Auditor procedure"
section of <kb-root>/.github/skills/kb-audit/SKILL.md, then audit:
Source: <repo path>/<source path>     Document: <kb-root>/<doc path>
```

### Auditor procedure

Work in this order — source first — so the document cannot anchor what you see:

1. **Read the source file only.** Write down, for yourself: every unit (per the language guide in `kb-document-file/references/languages.md`), and for each unit its inputs and outputs, its calls to project code, the project types it uses, and its side effects. For a `_directory.md`, the "source" is the set of non-code files directly in that directory: each config file is a unit, and you check what it is said to control, that no secret values were copied, that no file from a subdirectory crept in, and that the Referenced-by column for assets matches a search of the repo.
2. **Now read the document** and compare, counting:

   | Counter | Meaning |
   |---|---|
   | `units_src` | units in source |
   | `units_ok` | units present in both |
   | `units_missing` | in source, not in document |
   | `units_invented` | in document, not in source |
   | `sum_ok` / `sum_wrong` | unit summaries that are accurate / that state something false or miss the main behaviour |
   | `calls_src` | calls to project code in source |
   | `calls_ok` | documented and pointing at the right target |
   | `calls_wrong` | documented but wrong target, wrong method, or not in source |
   | `calls_missing` | in source, neither linked nor listed under Unresolved |
   | `types_src`, `types_ok`, `types_wrong`, `types_missing` | same, for project types used |
   | `io_src`, `io_ok`, `io_wrong`, `io_missing` | same, for the inputs and outputs in the Data dependencies table |
   | `fm_wrong` | wrong or missing frontmatter facts: `role`, `entry_point`, `exposes`, `calls_http`, `publishes`, `subscribes`, `data` |

   An item honestly written as an `unresolved:` line is not wrong and not missing; count it in `calls_src` and report it separately as `unresolved`. To judge whether a link's target is right, open the target document's heading (and the target source if still in doubt).
3. **Record the verdict in the document** (you own it for this step):
   - no defects → set `kb_status: verified`, add `verified_on: <date>`;
   - any defect → set `kb_status: needs-repair` and add a section above `## Human notes`:

     ```markdown
     ## Audit findings
     - MISSING unit `recalculateTotals` L210–L244
     - WRONG call in `getCustomer`: links CustomerMapper.toEntity, source calls toDTO (L55)
     - WRONG frontmatter: `data` omits `customer.address (write)` (L131)
     ```
   Do not fix anything. The auditor who repairs their own findings stops looking for more.
4. **Reply with one line:**
   `<path> | verified|needs-repair | units a/b/c/d | sum e/f | calls g/h/i/j | types k/l/m/n | io r/s/t/u | fm p | unresolved q`

## Part 3 — Report

Sum the counters and write `_kb/audits/AUDIT-NNN.md` (next free number):

```markdown
---
kb_type: audit
repo: <repo>
audit: 3
date: <date>
source_commit: <sha>
sample: 30
verdict: PASS
---
# Audit 3 — <repo>

## Structural
| Check | Result | Target |
|---|---|---|
| Mirror (docs / eligible files) | 1104 / 1104 | equal |
| Unfinished documents | 0 | 0 |
| Broken links | 0 | 0 |

## Sampled accuracy
| Measure | Value | Target |
|---|---|---|
| Unit recall — units_ok / units_src | 98.9% | ≥ 98% |
| Unit precision — units_ok / (units_ok + units_invented) | 100% | ≥ 99% |
| Summary correctness — sum_ok / (sum_ok + sum_wrong) | 93% | ≥ 90% |
| Call precision — calls_ok / (calls_ok + calls_wrong) | 95% | ≥ 95% |
| Call recall — calls_ok / calls_src | 91% | ≥ 90% |
| Type precision / recall | 97% / 96% | ≥ 95% |
| Input/output precision / recall | 98% / 97% | ≥ 95% |
| Frontmatter errors per file | 0.1 | ≤ 0.2 |
| Unresolved share of calls | 4% | report only |

## Coverage of verification
Verified documents: 87 of 1104 (7.9%) after this audit.

## Defects by kind and where they cluster
## Files needing repair
## Recommendation
```

Precision and recall are both reported because either alone can be gamed: a document that lists almost nothing has perfect precision.

**Verdict:** PASS only if every structural check meets its target and every sampled measure meets its target. Otherwise FAIL.

**Recommendation — look at where defects cluster, not just the total:**
- scattered, few → repair the listed files (`kb-repair`), then audit again;
- concentrated in one directory, one language or one role (say, every Angular template misses its handlers) → the sample is telling you about the unsampled files too. Recommend resetting that whole group to `stub` and re-documenting it, and say whether the language guide needs a line added so the miss does not recur;
- high unresolved share → recommend another `kb-link` resolve pass before more auditing.

Update the Audit row in the manifest and append to the run log. Tell the user the verdict, the weakest measure, and the next step. A PASS means the repo is ready for a developer's review, not that it replaces one.
