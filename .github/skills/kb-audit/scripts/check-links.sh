#!/usr/bin/env bash
# List broken links in knowledge-base documents. Needs only bash, grep, sed.
#
# usage: check-links.sh <kb-root> [subdir e.g. backend/customer-service]
# Checks standard Markdown links  [label](relative/path.md#heading)  and  [label](#heading).
# A link is broken when its target file does not exist, when it escapes the
# knowledge base, or when it names a heading that the target file does not have.
# Links to http(s):, mailto: and non-.md targets are ignored.
set -euo pipefail

[ $# -ge 1 ] || { echo "usage: $0 <kb-root> [subdir]" >&2; exit 2; }
KB=$(cd "$1" && pwd)
SCOPE="$KB/${2:-}"
[ -d "$SCOPE" ] || { echo "no such directory: $SCOPE" >&2; exit 2; }

checked=0; broken=0

has_heading() { # file, heading text (exact, or case-insensitive as GitHub/Obsidian match)
  sed -n -E 's/^#{1,6} +//p' "$1" | sed -E 's/[[:space:]]+$//' | grep -Fxiq -- "$2"
}

normalize() { # resolve . and .. in an absolute path without touching the filesystem
  local IFS=/ part out=()
  for part in $1; do
    case "$part" in
      ''|.) ;;
      ..) [ ${#out[@]} -gt 0 ] && unset 'out[${#out[@]}-1]' ;;
      *) out+=("$part") ;;
    esac
  done
  printf '/%s' "${out[@]}"
}

while IFS= read -r doc; do
  rel=${doc#"$KB/"}
  dir=$(dirname "$doc")
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    lineno=${hit%%:*}
    target=${hit#*](}; target=${target%)}
    case "$target" in http:*|https:*|mailto:*|'') continue;; esac
    file=${target%%#*}
    anchor=""
    case "$target" in *'#'*) anchor=${target#*#};; esac
    file=${file//%20/ }
    anchor=${anchor//%20/ }

    if [ -z "$file" ]; then
      tf=$doc
    else
      case "$file" in *.md) ;; *) continue;; esac
      tf=$(normalize "$dir/$file")
      checked=$((checked+1))
      case "$tf" in
        "$KB"/*) ;;
        *) echo "BROKEN escapes | $rel:$lineno | $file"; broken=$((broken+1)); continue;;
      esac
      if [ ! -f "$tf" ]; then
        echo "BROKEN file    | $rel:$lineno | ${tf#"$KB/"}"
        broken=$((broken+1)); continue
      fi
    fi
    if [ -n "$anchor" ]; then
      [ -z "$file" ] && checked=$((checked+1))
      if ! has_heading "$tf" "$anchor"; then
        echo "BROKEN heading | $rel:$lineno | ${tf#"$KB/"}#$anchor"
        broken=$((broken+1))
      fi
    fi
  done < <(grep -n -o -E '\]\([^)[:space:]]+\)' "$doc" 2>/dev/null || true)
done < <(find "$SCOPE" -type f -name '*.md' -not -name 'KB-CONTRACT.md' -not -path '*/.github/*' -not -path '*/.claude/*' | sort)

echo
echo "Links checked: $checked   Broken: $broken"
[ "$broken" -eq 0 ]
