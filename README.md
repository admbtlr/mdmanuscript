# mdmanuscript

Render Markdown files to a manuscript-format PDF on macOS: Times New Roman, 12 pt, double-spaced, 1-inch margins (A4), aligned left (ragged right). Multiple Markdown files are rendered consecutively into a single PDF, which is saved to a temporary directory and opened immediately.

## Formatting

- Paragraphs are indented 0.5 in on the first line, with no extra vertical space between them.
- The first paragraph of the document and the first paragraph after a heading or a `----` divider are flush left (not indented).
- A `----` divider (also `***` or `___`) renders as one empty line, with no horizontal rule.
- Inline tags written as `#tagname#` are stripped from the output, including tags containing spaces such as `#May 25#` (tags inside inline code and code blocks stay verbatim). Any `#...#` span counts as a tag, so prose using `#` pairs for something else (e.g. `issue #12 and #13`) would also be partially stripped.
- All other Markdown (bold, italic, headings, lists, links, code, tables, footnotes) is rendered normally.

## Requirements

- [pandoc](https://pandoc.org) — `brew install pandoc`
- One PDF engine:
  - `brew install --cask mactex` (provides XeLaTeX; best typography), or
  - `brew install weasyprint` (lighter alternative)

The script uses XeLaTeX when available and falls back to weasyprint otherwise.

## Install

```sh
cp mdmanuscript.sh /usr/local/bin/mdmanuscript
chmod +x /usr/local/bin/mdmanuscript
```

## Usage

```sh
mdmanuscript                 # render all .md files in the current directory, recursively
mdmanuscript notes.md        # render a single Markdown file
mdmanuscript path/to/dir     # render all .md files in that directory, recursively
```

Directories are searched recursively: at each level, files and subdirectories are sorted together by name, and subdirectories are descended into at their sorted position (depth-first), so files and directories interleave in the render order. The PDF is written to a temporary directory (its path is printed to stdout) and opened with the default PDF viewer. Run `mdmanuscript --help` for a summary.
