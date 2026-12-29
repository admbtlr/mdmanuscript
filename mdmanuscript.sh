#!/usr/bin/env bash
#
# mdmanuscript.sh — render Markdown to a manuscript-format PDF on macOS.
#
# Format: Times New Roman, 12 pt, double-spaced, 1-inch margins (A4),
# aligned left (ragged right). Paragraphs are indented 0.5 in with no extra
# vertical space between them; the first paragraph of the document and the
# first paragraph after a heading or a `----` divider are flush left.
# A `----` divider (also `***` / `___`) renders as one empty line, with no
# horizontal rule. Inline tags written as `#tagname#` (including tags with
# spaces, like `#May 25#`) are stripped from the output (tags inside code
# are left verbatim).
# Multiple Markdown files are rendered consecutively into a single PDF.
# Directories are searched recursively: at each level, files and
# subdirectories are sorted together by name, and subdirectories are
# descended into at their sorted position (depth-first).
# The PDF is written to a temporary directory and opened immediately.
#
# Usage:
#   mdmanuscript.sh                 Render all .md files in the current directory
#                                   and its subdirectories
#   mdmanuscript.sh notes.md        Render a single Markdown file
#   mdmanuscript.sh path/to/dir     Render all .md files in that directory
#                                   and its subdirectories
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
  collect "$dir"
fi

[[ ${#inputs[@]} -gt 0 ]] || die "no Markdown files found in ${dir:-.}"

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

# Shared Lua filter: turns `----` dividers into one empty line (no rule) and
# keeps the first paragraph of the document / after a divider flush left.
lua_filter="$tmpdir/manuscript.lua"
cat > "$lua_filter" <<'EOF'
local first_para = true
local after_divider = false
local is_latex = FORMAT:match('latex') ~= nil

function HorizontalRule(el)
  after_divider = true
  if is_latex then
    return pandoc.RawBlock('latex', '\\vspace{\\baselineskip}')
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
  return pandoc.Div({ el }, pandoc.Attr('', { 'noindent' }, {}))
end

-- Strip inline tags written as `#tagname#`, including tags containing
-- spaces such as `#May 25#`. Matching happens on the whole inline list,
-- because pandoc splits text at spaces into separate Str elements. A tag
-- opens with `#` directly against non-space text and closes the same way;
-- spans that do not meet that shape are left alone. Code (inline and
-- blocks) is verbatim text, not Str elements, so tags inside code are
-- left untouched.
local function is_tag_content(s)
  return s ~= '' and not s:match('^%s') and not s:match('%s$')
end

function Inlines(inlines)
  local out = {}
  local i = 1
  local n = #inlines
  while i <= n do
    local el = inlines[i]
    local handled = false
    if el.t == 'Str' then
      local p = el.text:find('#', 1, true)
      while p and not handled do
        local parts = {}
        local j = i
        local from = p + 1
        local close_j, close_pos
        while j <= n and not close_j do
          local cur = inlines[j]
          local s
          if cur.t == 'Str' then
            s = cur.text
          elseif cur.t == 'Space' then
            s = ' '
          else
            break
          end
          local h = s:find('#', from, true)
          if h then
            table.insert(parts, s:sub(from, h - 1))
            close_j, close_pos = j, h
          else
            table.insert(parts, s:sub(from))
            j = j + 1
            from = 1
          end
        end
        if close_j and is_tag_content(table.concat(parts)) then
          local prefix = el.text:sub(1, p - 1)
          if prefix ~= '' then
            table.insert(out, pandoc.Str(prefix))
          end
          local last = inlines[close_j]
          local suffix = last.t == 'Str' and last.text:sub(close_pos + 1) or ''
          if suffix ~= '' then
            table.insert(out, pandoc.Str(suffix))
          end
          i = close_j + 1
          handled = true
        else
          p = el.text:find('#', p + 1, true)
        end
      end
    end
    if not handled then
      table.insert(out, el)
      i = i + 1
    end
  end
  return out
end
EOF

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
  pandoc "${inputs[@]}" \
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
    --metadata pagetitle="${output_name%.pdf}" \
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
  pandoc "${inputs[@]}" \
    --from markdown \
    --pdf-engine=weasyprint \
    --lua-filter="$lua_filter" \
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
