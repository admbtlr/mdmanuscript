#!/usr/bin/env bash
#
# mdmanuscript.sh — render Markdown to a manuscript-format PDF (or DOCX
# with -d) on macOS.
#
# Format: Times New Roman, 12 pt, double-spaced, 1-inch margins (A4),
# aligned left (ragged right). Paragraphs are indented 0.5 in with no extra
# vertical space between them; the first paragraph of the document and the
# first paragraph after a heading or a `----` divider are flush left.
# A `----` divider (also `***` / `___`) renders as one empty line, with no
# horizontal rule. Ulysses tags are stripped from the last line of each
# file, where Ulysses always places them: both `#tag` and
# `#tag with whitespace#` forms are recognized, and a last line consisting
# entirely of tags is removed. `#` characters anywhere else are left alone.
# Multiple Markdown files are rendered consecutively into a single output
# file. Directories are searched recursively: at each level, files and
# subdirectories are sorted together by name, and subdirectories are
# descended into at their sorted position (depth-first).
# The output is written to a temporary directory and opened immediately.
#
# Usage:
#   mdmanuscript.sh [-d]                 Render all .md files in the current
#                                        directory and its subdirectories
#   mdmanuscript.sh [-d] notes.md        Render a single Markdown file
#   mdmanuscript.sh [-d] path/to/dir     Render all .md files in that directory
#                                        and its subdirectories
#   -d                                    Create a DOCX instead of a PDF
#
# Dependencies (via Homebrew):
#   brew install pandoc
#   PDF output also needs one PDF engine:
#     brew install --cask mactex    # provides xelatex; best typography, or
#     brew install weasyprint       # lighter alternative
#   DOCX output (-d) needs only pandoc.
#
# Install this script:
#   cp mdmanuscript.sh /usr/local/bin/mdmanuscript && chmod +x /usr/local/bin/mdmanuscript

set -euo pipefail

die() { printf 'mdmanuscript: %s\n' "$*" >&2; exit 1; }

usage() {
  sed -n '/^# Usage:/,/^#$/{/^#/!d; s/^# \{0,1\}//; p}' "$0"
}

# Embedded manuscript reference DOCX (base64), used for -d output so the
# styling is identical regardless of the installed pandoc version:
# Times New Roman 12 pt, double-spaced, no extra paragraph spacing, 0.5 in
# first-line indents with flush-left first paragraphs, A4, 1-inch margins.
reference_doc_b64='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
ZWxzUEsFBgAAAAAQABAADAQAAAskAAAAAA=='

format=pdf
arg=""
have_arg=0
while [[ $# -gt 0 ]]; do
  case $1 in
    -d) format=docx ;;
    -h|--help) usage; exit 0 ;;
    -*) die "unknown option: $1; see --help" ;;
    *)
      [[ $have_arg -eq 0 ]] || die "expected at most one argument (a .md file or a directory); see --help"
      arg=$1
      have_arg=1
      ;;
  esac
  shift
done

command -v pandoc >/dev/null 2>&1 || die "pandoc not found (brew install pandoc)"

inputs=()
dir=""

# Recursively collect Markdown files. At each level, files and directories
# are sorted together by name, and directories are descended into at their
# sorted position, so the render order is a depth-first traversal with files
# and directories interleaved. (Line-based listing: fine for any filename
# without a literal newline.)
collect() {
  local d=$1 entry
  while IFS= read -r entry; do
    if [[ -d $entry ]]; then
      collect "$entry"
    else
      case $entry in
        *.[mM][dD]|*.[mM][aA][rR][kK][dD][oO][wW][nN]) inputs+=("$entry") ;;
      esac
    fi
  done < <(find "$d" -mindepth 1 -maxdepth 1 -print | LC_ALL=C sort)
}

if [[ $have_arg -eq 0 ]]; then
  dir="."
elif [[ -f $arg ]]; then
  inputs+=("$arg")
elif [[ -d $arg ]]; then
  dir=$arg
else
  die "not a file or directory: $arg"
fi

if [[ -n $dir ]]; then
  collect "$dir"
fi

[[ ${#inputs[@]} -gt 0 ]] || die "no Markdown files found in ${dir:-.}"

# Output name: a single input keeps its own name, otherwise a generic one.
if [[ $format == docx ]]; then
  ext=docx
  label=DOCX
else
  ext=pdf
  label=PDF
fi
if [[ ${#inputs[@]} -eq 1 ]]; then
  base=$(basename "${inputs[0]}")
  output_name="${base%.*}.$ext"
else
  output_name="manuscript.$ext"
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

# Copy the inputs to the temporary directory with Ulysses tags stripped.
# Ulysses always places tags on the last line of a file, in either `#tag`
# or `#tag with whitespace#` form, so a last line consisting entirely of
# tags is blanked. Originals are never modified, and `#` anywhere else in
# the document is left alone. Cleaned copies get indexed names so files
# with the same basename in different directories cannot collide.
pandoc_inputs=()
n=0
for f in "${inputs[@]}"; do
  n=$((n + 1))
  cleaned="$tmpdir/input-$n.md"
  awk '
    BEGIN {
      tag = "#([^ \t\r#][^#]*[^ \t\r#]#|[^ \t\r#]#|[^ \t\r#]+)"
      re = "^[ \t\r]*" tag "([ \t\r]+" tag ")*[ \t\r]*$"
    }
    { line[NR] = $0 }
    END {
      last = 0
      for (i = NR; i >= 1; i--) {
        if (line[i] ~ /[^ \t\r]/) { last = i; break }
      }
      if (last > 0 && line[last] ~ re) line[last] = ""
      for (i = 1; i <= NR; i++) print line[i]
    }
  ' "$f" > "$cleaned"
  pandoc_inputs+=("$cleaned")
done

# Shared Lua filter: turns `----` dividers into one empty line (no rule) and
# keeps the first paragraph of the document / after a divider flush left.
lua_filter="$tmpdir/manuscript.lua"
cat > "$lua_filter" <<'EOF'
local first_para = true
local after_divider = false
local is_latex = FORMAT:match('latex') ~= nil
local is_docx = FORMAT:match('docx') ~= nil

function HorizontalRule(el)
  after_divider = true
  if is_latex then
    return pandoc.RawBlock('latex', '\\vspace{\\baselineskip}')
  end
  if is_docx then
    return pandoc.Para({ pandoc.Space() })
  end
  return pandoc.RawBlock('html', '<div class="page-divider"></div>')
end

function Para(el)
  local noindent = first_para or after_divider
  first_para = false
  after_divider = false
  if not noindent then
    return el
  end
  if is_latex then
    table.insert(el.content, 1, pandoc.RawInline('latex', '\\noindent{}'))
    return el
  end
  if is_docx then
    return pandoc.Div({ el }, pandoc.Attr('', {}, { { 'custom-style', 'First Paragraph' } }))
  end
  return pandoc.Div({ el }, pandoc.Attr('', { 'noindent' }, {}))
end

EOF

if [[ $format == docx ]]; then
  reference_doc="$tmpdir/reference.docx"
  if ! printf '%s' "$reference_doc_b64" | base64 -D > "$reference_doc" 2>/dev/null; then
    printf '%s' "$reference_doc_b64" | base64 -d > "$reference_doc" \
      || die "could not decode the embedded reference DOCX"
  fi
  pandoc "${pandoc_inputs[@]}" \
    --from markdown \
    --lua-filter="$lua_filter" \
    --resource-path="$resource_path" \
    --reference-doc="$reference_doc" \
    --metadata pagetitle="${output_name%.*}" \
    --output "$output"
else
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
\AtBeginDocument{%
  \raggedright
  \setlength{\parindent}{0.5in}%
  \setlength{\parskip}{0pt}%
}
EOF
    pandoc "${pandoc_inputs[@]}" \
      --from markdown \
      --pdf-engine=xelatex \
      --lua-filter="$lua_filter" \
      --include-in-header="$header" \
      --resource-path="$resource_path" \
      --variable fontsize=12pt \
      --variable papersize=a4 \
      --variable geometry:margin=1in \
      --variable mainfont="Times New Roman" \
      --variable monofont="Courier New" \
      --metadata pagetitle="${output_name%.*}" \
      --output "$output"
  else
    css="$tmpdir/manuscript.css"
    cat > "$css" <<'EOF'
@page { size: A4; margin: 1in; }
body {
  max-width: none;
  margin: 0;
  padding: 0;
  font-family: "Times New Roman", Times, serif;
  font-size: 12pt;
  line-height: 2;
  text-align: left;
}
p { margin: 0; text-indent: 0.5in; }
.noindent > p { text-indent: 0; }
h1 + p, h2 + p, h3 + p, h4 + p, h5 + p, h6 + p { text-indent: 0; }
.page-divider { height: 2em; }
code, pre { font-family: "Courier New", Courier, monospace; }
EOF
    pandoc "${pandoc_inputs[@]}" \
      --from markdown \
      --pdf-engine=weasyprint \
      --lua-filter="$lua_filter" \
      --css="$css" \
      --resource-path="$resource_path" \
      --metadata pagetitle="${output_name%.*}" \
      --output "$output"
  fi
fi

printf '%s written to %s\n' "$label" "$output"

if command -v open >/dev/null 2>&1; then
  open "$output" || printf 'Could not open the output automatically; please open: %s\n' "$output" >&2
else
  printf 'Open it with your document viewer: %s\n' "$output"
fi
