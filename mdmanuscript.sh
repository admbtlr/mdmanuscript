#!/usr/bin/env bash
#
# mdmanuscript.sh — render Markdown to a manuscript-format PDF on macOS.
#
# Format: Times New Roman, 12 pt, double-spaced, 1-inch margins (US Letter).
# Multiple Markdown files are rendered consecutively into a single PDF.
# The PDF is written to a temporary directory and opened immediately.
#
# Usage:
#   mdmanuscript.sh                 Render every .md file in the current directory
#   mdmanuscript.sh notes.md        Render a single Markdown file
#   mdmanuscript.sh path/to/dir     Render every .md file in that directory
#
# Dependencies (via Homebrew):
#   brew install pandoc
#   plus one PDF engine:
#     brew install --cask mactex    # provides xelatex; best typography, or
#     brew install weasyprint       # lighter alternative
#
# Install this script:
#   cp mdmanuscript.sh /usr/local/bin/mdmanuscript && chmod +x /usr/local/bin/mdmanuscript

set -euo pipefail

die() { printf 'mdmanuscript: %s\n' "$*" >&2; exit 1; }

usage() {
  sed -n '/^# Usage:/,/^#$/{/^#/!d; s/^# \{0,1\}//; p}' "$0"
}

case ${1:-} in
  -h|--help) usage; exit 0 ;;
esac

[[ $# -le 1 ]] || die "expected at most one argument (a .md file or a directory); see --help"

command -v pandoc >/dev/null 2>&1 || die "pandoc not found (brew install pandoc)"

inputs=()
dir=""

if [[ $# -eq 0 ]]; then
  dir="."
elif [[ -f $1 ]]; then
  inputs+=("$1")
elif [[ -d $1 ]]; then
  dir=$1
else
  die "not a file or directory: $1"
fi

if [[ -n $dir ]]; then
  while IFS= read -r -d '' f; do
    inputs+=("$f")
  done < <(find "$dir" -maxdepth 1 -type f \( -iname '*.md' -o -iname '*.markdown' \) -print0)
fi

[[ ${#inputs[@]} -gt 0 ]] || die "no Markdown files found in ${dir:-.}"

# Sort so multi-file renders come out in a deterministic order.
# (Line-based sort: fine for any filename without a literal newline.)
if [[ ${#inputs[@]} -gt 1 ]]; then
  sorted=()
  while IFS= read -r f; do
    sorted+=("$f")
  done < <(printf '%s\n' "${inputs[@]}" | sort)
  inputs=("${sorted[@]}")
fi

# Output name: a single input keeps its own name, otherwise a generic one.
if [[ ${#inputs[@]} -eq 1 ]]; then
  base=$(basename "${inputs[0]}")
  output_name="${base%.*}.pdf"
else
  output_name="manuscript.pdf"
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/mdmanuscript.XXXXXXXX")
output="$tmpdir/$output_name"

# Let images and other resources resolve relative to each input file.
resource_path=""
for f in "${inputs[@]}"; do
  d=$(dirname "$f")
  case ":$resource_path:" in
    *":$d:"*) ;;
    *) resource_path="${resource_path:+$resource_path:}$d" ;;
  esac
done

# Pick the first available PDF engine.
if command -v xelatex >/dev/null 2>&1; then
  engine=xelatex
elif command -v weasyprint >/dev/null 2>&1; then
  engine=weasyprint
else
  die "no PDF engine found; install MacTeX (xelatex) or weasyprint — see --help"
fi

if [[ $engine == xelatex ]]; then
  header="$tmpdir/manuscript-header.tex"
  cat > "$header" <<'EOF'
\usepackage{setspace}
\doublespacing
EOF
  pandoc "${inputs[@]}" \
    --from markdown \
    --pdf-engine=xelatex \
    --include-in-header="$header" \
    --resource-path="$resource_path" \
    --variable fontsize=12pt \
    --variable papersize=letter \
    --variable geometry:margin=1in \
    --variable mainfont="Times New Roman" \
    --variable monofont="Courier New" \
    --metadata pagetitle="${output_name%.pdf}" \
    --output "$output"
else
  css="$tmpdir/manuscript.css"
  cat > "$css" <<'EOF'
@page { size: Letter; margin: 1in; }
body {
  max-width: none;
  margin: 0;
  padding: 0;
  font-family: "Times New Roman", Times, serif;
  font-size: 12pt;
  line-height: 2;
}
code, pre { font-family: "Courier New", Courier, monospace; }
EOF
  pandoc "${inputs[@]}" \
    --from markdown \
    --pdf-engine=weasyprint \
    --css="$css" \
    --resource-path="$resource_path" \
    --metadata pagetitle="${output_name%.pdf}" \
    --output "$output"
fi

printf 'PDF written to %s\n' "$output"

if command -v open >/dev/null 2>&1; then
  open "$output" || printf 'Could not open the PDF automatically; please open: %s\n' "$output" >&2
else
  printf 'Open it with your PDF viewer: %s\n' "$output"
fi
