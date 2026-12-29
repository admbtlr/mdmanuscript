# mdmanuscript

Render Markdown files to a manuscript-format PDF (or DOCX with `-d`) on macOS: Times New Roman, 12 pt, double-spaced, 1-inch margins (A4), aligned left (ragged right). Multiple Markdown files are rendered consecutively into a single output file, which is saved to a temporary directory and opened immediately.

## Formatting

- Paragraphs are indented 0.5 in on the first line, with no extra vertical space between them.
- The first paragraph of the document and the first paragraph after a heading or a `----` divider are flush left (not indented).
- A `----` divider (also `***` or `___`) renders as one empty line, with no horizontal rule.
- Ulysses tags are stripped from the last line of each file, where Ulysses always places them: both `#tag` and `#tag with whitespace#` forms are recognized, and a last line consisting entirely of tags is removed. `#` characters anywhere else in the document are left untouched. Stripping happens on temporary copies (via `awk`, standard on macOS); your original files are never modified.
- All other Markdown (bold, italic, headings, lists, links, code, tables, footnotes) is rendered normally.

## Requirements

- [pandoc](https://pandoc.org) — `brew install pandoc`
- One PDF engine (PDF output only):
  - `brew install --cask mactex` (provides XeLaTeX; best typography), or
  - `brew install weasyprint` (lighter alternative)

The script uses XeLaTeX when available and falls back to weasyprint otherwise. DOCX output (`-d`) needs only pandoc: it uses an embedded reference DOCX, so the manuscript styling is identical regardless of the installed pandoc version.

## Install

```sh
cp mdmanuscript.sh /usr/local/bin/mdmanuscript
chmod +x /usr/local/bin/mdmanuscript
```

## Usage

```sh
mdmanuscript                 # render all .md files in the current directory, recursively
mdmanuscript -d              # same, but create a DOCX instead of a PDF
mdmanuscript notes.md        # render a single Markdown file
mdmanuscript path/to/dir     # render all .md files in that directory, recursively
```

Directories are searched recursively: at each level, files and subdirectories are sorted together by name, and subdirectories are descended into at their sorted position (depth-first), so files and directories interleave in the render order. The output is written to a temporary directory (its path is printed to stdout) and opened with the default viewer. Run `mdmanuscript --help` for a summary.
