---
name: kb-visualize
description: Builds the local, navigable map of the knowledge base - a single web page that opens from disk with nothing installed and lets people drill from the whole system down through repositories, directories and files to individual methods, follow flows step by step, and see what a change affects. Use this whenever the user wants to see, visualise, browse, diagram, graph or "open the map of" the knowledge base, asks for an architecture view, dependency graph, impact view or onboarding view, wants the viewer refreshed after documents changed, or asks why something is missing from or wrong in the map.
---

# kb-visualize

Turns the Markdown knowledge base into a page people can explore. The page is a fixed, tested file shipped with this skill (`assets/viewer.html`); this skill never writes viewer code. Its job is to package the documents so the page can read them, check that what the page shows is trustworthy, and tell the user how to open it.

The Markdown stays the only source of truth. Everything under `<kb-root>/_viewer/` is derived from it and can be deleted and rebuilt at any time. Never edit files in `_viewer/` by hand, and never fix the map there: a wrong or missing box means a wrong or missing line in a document, which is fixed in that document (by `kb-repair`, or by the stage that owns the line).

## What the page shows

| Layer | What the reader sees | Comes from |
|---|---|---|
| System | areas and how they rely on each other | all relationship lines, rolled up |
| Area → repository → directory | boxes for what is inside, arrows for links between them, dashed boxes for neighbours outside | the mirrored directory tree |
| File | its methods, and which methods and types they touch | `###` units and their relationship lines |
| Method | description, inputs and outputs, what it uses, what uses it | the unit text and the Data dependencies table |
| Flow | the steps of one business action, in order, across repositories | `_kb/flows/*.md` |
| Impact | what a change to the selected thing can affect and what it relies on, with a checklist to copy | a walk over the links |
| Shared resources | tables, topics and endpoints named in code; how repositories touch without calling each other | `reads`, `writes`, `publishes`, `subscribes`, `http` lines |
| Tours | ordered reading paths for new people | `_kb/tours/*.md` |

An outbound `http` line is joined to the file whose `exposes` frontmatter lists the same method and path, which is what connects a frontend screen to the backend controller behind it. Such joins are shown dashed, as inferred.

## Build

1. Confirm the kb-root (the folder containing `KB-CONTRACT.md`).
2. Run the packager from the kb-root:

   ```
   bash .github/skills/kb-visualize/scripts/build-graph.sh .
   ```

   It copies the viewer to `_viewer/index.html` and writes `_viewer/data/`: one script file per repository holding that repository's documents as text, plus an index. It needs only `bash`, `find`, `sort`, `xargs` and `awk` (Git Bash on Windows has all of them). It reads Markdown and writes only inside `_viewer/`.
3. Report the document count and data size it prints, and the path to open: `_viewer/index.html`, by double-click. No server is needed.

If the data is large enough to make the page slow (a rough guide: over about 150 MB), rebuild with `--lite` as the last argument. That drops prose and keeps structure, so the map, flows and impact views are unchanged and the side panel shows less text. Say that you did this.

**No terminal available.** Copy `assets/viewer.html` to `<kb-root>/_viewer/index.html` and tell the user to open it and choose the knowledge base folder when the page asks. The page then reads the Markdown itself, in the browser, on their machine. Do not try to write the data files by hand.

## Check what you built

The page reports its own gaps; read them before telling anyone the map is ready.

- The packager's document count should be close to the number of file and directory documents in the manifests. A large shortfall means a repository directory was missed.
- Open the page (or ask the user to) and look at the System panel on the right: it shows files, links and flows, and a warning when links point at missing documents. Any such warning means `kb-audit`'s link check should be run and the documents repaired.
- A repository that shows boxes but no arrows has not been through the document stage yet, or its documents hold prose instead of relationship lines. A repository with arrows inside but none to its neighbours has not been through `kb-cross-repo`, or its `exposes` entries do not match the callers' `http` lines.
- Greyed boxes are stubs.

Tell the user plainly which of these apply. A map of a half-built knowledge base is useful, but only if the reader knows which half.

## When to rebuild

After any stage that changes documents (document, link, repair, sync, cross-repo), and after pulling changes. The packager replaces `_viewer/data/` completely each time, so a rebuild is always safe.

## Sharing it

`_viewer/` can be committed, so that anyone who clones the repository can open the page immediately, or ignored, so that each person builds it after pulling. Committing costs repository size, because the data repeats the documents. This is the user's choice; ask once and record the answer in `START-HERE.md`. If it is ignored, people without a terminal can still use the page through its folder picker.

## What it cannot show

Say these when they matter to the question being asked:

- Anything written as `unresolved:` has no arrow. It is listed in the side panel of the method that has it.
- Code in repositories not yet documented does not exist as far as the map is concerned. "Nothing uses this" means "nothing documented uses this".
- An HTTP join lands on the file that exposes the endpoint, not on one method, so impact across an HTTP boundary is slightly wider than reality.
- Mermaid diagrams inside documents are not drawn by the page; it draws its own diagrams from the links. The Mermaid ones still render on GitHub and in VS Code.
