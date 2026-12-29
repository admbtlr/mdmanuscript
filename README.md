# mdmanuscript

Render Markdown files to a manuscript-format PDF on macOS: Times New Roman, 12 pt, double-spaced, 1-inch margins (US Letter). Multiple Markdown files are rendered consecutively into a single PDF, which is saved to a temporary directory and opened immediately.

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
mdmanuscript                 # render all .md files in the current directory
mdmanuscript notes.md        # render a single Markdown file
mdmanuscript path/to/dir     # render all .md files in that directory
```

Files are processed in sorted order. The PDF is written to a temporary directory (its path is printed to stdout) and opened with the default PDF viewer. Run `mdmanuscript --help` for a summary.
