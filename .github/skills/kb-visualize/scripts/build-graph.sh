#!/usr/bin/env bash
# build-graph.sh — package the knowledge base for the local viewer.
#
#   build-graph.sh <kb-root> [--lite]
#
# Writes <kb-root>/_viewer/index.html (the viewer) and <kb-root>/_viewer/data/*.js
# (the Markdown documents wrapped as script files, one per repository, so the page
# can load them from disk with no web server). Needs only bash, find, sort, xargs, awk.
# Everything in _viewer/ is derived: delete it and run this again at any time.
#
# --lite  keep only frontmatter, headings, summaries, relationship lines, steps and
#         tables (drops prose). Use when the full data is too large for the browser.
set -euo pipefail

KB="${1:?usage: build-graph.sh <kb-root> [--lite]}"
LITE=0; [ "${2:-}" = "--lite" ] && LITE=1
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$KB/KB-CONTRACT.md" ] || { echo "error: $KB is not a knowledge base root (no KB-CONTRACT.md)" >&2; exit 1; }
[ -f "$SKILL_DIR/assets/viewer.html" ] || { echo "error: viewer.html missing from $SKILL_DIR/assets" >&2; exit 1; }

cd "$KB"
mkdir -p _viewer/data
rm -f _viewer/data/*.js
cp "$SKILL_DIR/assets/viewer.html" _viewer/index.html

# One data file per repository; database/ and global/ are one unit each.
units=()
for area in backend frontend infrastructure; do
  [ -d "$area" ] || continue
  for d in "$area"/*/; do [ -d "$d" ] && units+=("${d%/}"); done
done
for extra in database global; do [ -d "$extra" ] && units+=("$extra"); done

files=()
total=0
for u in "${units[@]:-}"; do
  [ -n "$u" ] || continue
  out="$(printf '%s' "$u" | sed 's|/|__|g; s|[^A-Za-z0-9_.-]|_|g').js"
  find "$u" -type f -name '*.md' ! -path '*/_kb/audits/*' ! -name 'MANIFEST.md' -print0 \
    | LC_ALL=C sort -z \
    | xargs -0 -r awk -v lite="$LITE" '
        function esc(s,   n, a, i, r) {
          n = split(s, a, "\\"); r = a[1]; for (i = 2; i <= n; i++) r = r "\\\\" a[i]; s = r
          n = split(s, a, "\""); r = a[1]; for (i = 2; i <= n; i++) r = r "\\\"" a[i]; s = r
          gsub(/\r/, "", s); gsub(/\t/, "  ", s); gsub(/[\001-\037]/, "", s)
          return s
        }
        function keep(l) {
          if (fm) return 1
          return (l ~ /^#/ || l ~ /^>/ || l ~ /^\|/ || l ~ /^`/ || l ~ /^\*\*Defines/ || l ~ /^[ ]*- [a-z-]+:/ || l ~ /^[ ]*[0-9]+\. /)
        }
        FNR == 1 { if (open) print "\");"; printf "KB.doc(\"%s\",\"", esc(FILENAME); open = 1; fm = 0 }
        {
          if (FNR == 1 && $0 ~ /^---[ \r]*$/) fm = 1
          else if (fm && $0 ~ /^---[ \r]*$/) { printf "---\\n"; fm = 0; next }
          if (lite && !keep($0)) next
          printf "%s\\n", esc($0)
        }
        END { if (open) print "\");" }
      ' > "_viewer/data/$out"
  n=$(grep -c '^KB\.doc(' "_viewer/data/$out" || true)
  if [ "$n" -eq 0 ]; then rm -f "_viewer/data/$out"; continue; fi
  files+=("$out"); total=$((total + n))
  printf '  %-50s %6d documents\n' "$u" "$n"
done

{
  printf 'KB.manifest({built:"%s",lite:%s,files:[' "$(date '+%Y-%m-%d %H:%M')" "$LITE"
  sep=""
  for f in "${files[@]:-}"; do [ -n "$f" ] && { printf '%s"%s"' "$sep" "$f"; sep=","; }; done
  printf ']});\n'
} > _viewer/data/index.js

echo "Documents packaged: $total"
echo "Data size: $(du -sh _viewer/data | cut -f1)"
echo "Open: $KB/_viewer/index.html"
