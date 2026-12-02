#!/usr/bin/env bash
# Create the mirrored stub tree for one source repo inside the knowledge base.
# Needs only bash + git (git optional: falls back to find). Safe to re-run.
#
#   code file      -> <kb>/<area>/<repo>/<path>.md           (one stub each)
#   non-code file  -> listed in <kb>/<area>/<repo>/<dir>/_directory.md
#   excluded file  -> counted in the summary only
#
# usage: make-stubs.sh <source-repo> <kb-root> <area> [repo-name] [extra-excludes-file]
set -euo pipefail

[ $# -ge 3 ] || { echo "usage: $0 <source-repo> <kb-root> <area> [repo-name] [extra-excludes-file]" >&2; exit 2; }
SRC=$(cd "$1" && pwd)
KB=$(cd "$2" && pwd)
AREA=$3
NAME=${4:-$(basename "$SRC")}
EXTRA=${5:-}
OUT="$KB/$AREA/$NAME"

case "$AREA" in backend|frontend|infrastructure) ;; *) echo "area must be backend, frontend or infrastructure" >&2; exit 2;; esac
[ -f "$KB/KB-CONTRACT.md" ] || { echo "$KB does not look like a knowledge-base root (no KB-CONTRACT.md)" >&2; exit 2; }

# --- exclusions: reason<TAB>extended-regex, matched against the repo-relative path
RULES=$(cat <<'EOF'
dependency / build output	(^|/)(node_modules|bower_components|vendor|dist|build|target|out|bin|obj|coverage|__pycache__|\.gradle|\.mvn|\.next|\.nuxt|\.angular|\.terraform|\.venv|venv|\.cache|\.idea|\.vscode|\.git)/
lockfile / tool wrapper	(^|/)(package-lock\.json|npm-shrinkwrap\.json|yarn\.lock|pnpm-lock\.yaml|composer\.lock|Gemfile\.lock|poetry\.lock|Pipfile\.lock|Cargo\.lock|go\.sum|\.terraform\.lock\.hcl|gradlew|gradlew\.bat|mvnw|mvnw\.cmd)$
minified / generated	(\.min\.(js|css)|\.map|\.generated\.[a-z]+|\.g\.cs|\.pb\.go|_pb2\.py|\.snap)$
EOF
)
if [ -n "$EXTRA" ] && [ -f "$EXTRA" ]; then
  while IFS= read -r line; do
    case "$line" in ''|'#'*) continue;; esac
    RULES="$RULES"$'\n'"repo-specific (EXCLUDES.txt)	$line"
  done < "$EXTRA"
fi

# --- what is a code file (gets its own document)
CODE_EXT='java|kt|kts|groovy|scala|cs|vb|fs|go|rs|py|rb|php|pl|swift|m|mm|c|h|cc|cpp|hpp|dart|ex|exs|erl|clj|lua|r|js|jsx|mjs|cjs|ts|tsx|vue|svelte|html|htm|jsp|cshtml|razor|ftl|hbs|mustache|ejs|pug|twig|sql|psql|plsql|tf|tfvars|hcl|sh|bash|zsh|ps1|psm1|bat|cmd|proto|graphql|gql'
CODE_NAME='(^|/)(Dockerfile[^/]*|Jenkinsfile[^/]*|Makefile|\.gitlab-ci\.yml|azure-pipelines[^/]*\.ya?ml|bitbucket-pipelines\.yml|docker-compose[^/]*\.ya?ml|compose\.ya?ml)$'
CODE_PATH='(^|/)(\.github/workflows|\.circleci|k8s|kubernetes|helm|charts|manifests|kustomize|ansible|playbooks)/.*\.(ya?ml|json|tpl)$'

is_code() { # repo-relative path
  local p=$1 lower
  lower=$(printf '%s' "$p" | tr '[:upper:]' '[:lower:]')
  printf '%s\n' "$lower" | grep -Eq "\.($CODE_EXT)$" && return 0
  printf '%s\n' "$p" | grep -Eq "$CODE_NAME" && return 0
  printf '%s\n' "$p" | grep -Eq "$CODE_PATH" && return 0
  # in an infrastructure repo, YAML/JSON *is* the code
  [ "$AREA" = infrastructure ] && printf '%s\n' "$lower" | grep -Eq '\.(ya?ml|json|tpl|j2)$' && return 0
  return 1
}

if git -C "$SRC" rev-parse --git-dir >/dev/null 2>&1; then
  COMMIT=$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)
  LIST=$(git -C "$SRC" -c core.quotepath=off ls-files)
else
  COMMIT=unknown
  LIST=$(cd "$SRC" && find . -type f -not -path './.git/*' | sed 's|^\./||' | sort)
fi

EXC=$(mktemp); NON=$(mktemp); trap 'rm -f "$EXC" "$NON"' EXIT
total=0; code=0; created=0; existing=0; noncode=0

while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  [ -f "$SRC/$rel" ] || continue
  total=$((total+1))
  reason=""
  while IFS=$'\t' read -r r rx; do
    if printf '%s\n' "$rel" | grep -Eq -- "$rx"; then reason=$r; break; fi
  done <<< "$RULES"
  if [ -n "$reason" ]; then printf '%s\t%s\n' "$reason" "$rel" >> "$EXC"; continue; fi

  if is_code "$rel"; then
    code=$((code+1))
    doc="$OUT/$rel.md"
    if [ -e "$doc" ]; then existing=$((existing+1)); continue; fi
    mkdir -p "$(dirname "$doc")"
    lines=$(wc -l < "$SRC/$rel" | tr -d ' ')
    printf -- '---\nkb_type: file\nid: %s/%s/%s\narea: %s\nrepo: %s\nsource: %s\nsource_lines: %s\nkb_status: stub\n---\n' \
      "$AREA" "$NAME" "$rel" "$AREA" "$NAME" "$rel" "$lines" > "$doc"
    created=$((created+1))
  else
    noncode=$((noncode+1))
    d=$(dirname "$rel"); [ "$d" = "." ] && d=""
    if [ -s "$SRC/$rel" ] && ! grep -Iq . "$SRC/$rel" 2>/dev/null; then kind=asset; else kind=text; fi
    printf '%s\t%s\t%s\n' "$d" "$kind" "$(basename "$rel")" >> "$NON"
  fi
done <<< "$LIST"

# --- one _directory.md per directory that holds non-code files
dirs_created=0; dirs_existing=0; dirs_changed=""
if [ -s "$NON" ]; then
  while IFS= read -r d; do
    if [ -n "$d" ]; then ddoc="$OUT/$d/_directory.md"; id="$AREA/$NAME/$d"; src="$d"; else ddoc="$OUT/_directory.md"; id="$AREA/$NAME"; src="."; fi
    listing=$(awk -F'\t' -v d="$d" '$1==d {printf "- %s: `%s`\n", $2, $3}' "$NON" | sort)
    if [ -e "$ddoc" ]; then
      dirs_existing=$((dirs_existing+1))
      # report directories whose non-code files are not all mentioned in the existing document
      while IFS= read -r f; do
        grep -Fq -- "\`$f\`" "$ddoc" || { dirs_changed="$dirs_changed"$'\n'"- \`${src}/\` — \`$f\` is not described"; }
      done < <(awk -F'\t' -v d="$d" '$1==d {print $3}' "$NON")
      continue
    fi
    mkdir -p "$(dirname "$ddoc")"
    {
      printf -- '---\nkb_type: directory\nid: %s\narea: %s\nrepo: %s\nsource: %s\nkb_status: stub\n---\n' "$id" "$AREA" "$NAME" "$src"
      printf '## Non-code files to describe\n%s\n' "$listing"
    } > "$ddoc"
    dirs_created=$((dirs_created+1))
  done < <(cut -f1 "$NON" | sort -u)
fi

mkdir -p "$OUT/_kb"
excluded=$( [ -s "$EXC" ] && wc -l < "$EXC" | tr -d ' ' || echo 0 )

echo "## Mapping summary for $AREA/$NAME"
echo
echo "- Source commit: \`$COMMIT\`"
echo "- Files in source repo: $total"
echo "- Code files: $code (stubs created now: $created, documents already present: $existing)"
echo "- Non-code files: $noncode, described in $((dirs_created+dirs_existing)) directory documents (created now: $dirs_created)"
echo "- Excluded: $excluded"
echo
echo "| Excluded because | Files | Example |"
echo "|---|---|---|"
if [ -s "$EXC" ]; then
  cut -f1 "$EXC" | sort | uniq -c | while read -r n r; do
    ex=$(grep -F -- "$r"$'\t' "$EXC" | head -1 | cut -f2)
    echo "| $r | $n | \`$ex\` |"
  done
fi
echo
echo "### Orphaned documents (source file no longer exists)"
orphans=0
while IFS= read -r doc; do
  rel=${doc#"$OUT/"}; rel=${rel%.md}
  if [ ! -f "$SRC/$rel" ]; then echo "- \`$rel.md\`"; orphans=$((orphans+1)); fi
done < <(find "$OUT" -type f -name '*.md' -not -name '_directory.md' -not -path "$OUT/_kb/*" | sort)
[ "$orphans" -gt 0 ] || echo "- none"
echo
echo "### Directory documents missing a non-code file"
if [ -n "$dirs_changed" ]; then printf '%s\n' "${dirs_changed#$'\n'}"; else echo "- none"; fi
echo
mirror=$(find "$OUT" -type f -name '*.md' -not -name '_directory.md' -not -path "$OUT/_kb/*" | wc -l | tr -d ' ')
echo "Mirror check: $mirror code documents, $code code files in source, $orphans orphans."
