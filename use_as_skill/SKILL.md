---
name: md-table-formatter
description: Install and use the `md-table-formatter` Perl tool to align and width-check Markdown tables. Use this skill whenever the task involves formatting, aligning, or column-padding Markdown pipe tables, checking that table rows fit a width limit (e.g. for a 185-column terminal or a CI gate), converting TSV to Markdown tables, or fixing tables that overflow. Also use it when generating or editing documents that contain Markdown tables and you want them tidy and width-safe before delivery. Trigger on phrases like "format this table", "align the columns", "table is too wide", "check table width", "make the tables fit", or any time you are about to hand-write a wide Markdown table by hand instead of letting the tool align it.
---

# md-table-formatter

A single-file Perl tool (`md-table-formatter` by nkh) that takes messy Markdown pipe tables and re-aligns their columns, and — just as importantly — tells you when a row is too wide to fit. This skill installs the tool and explains how to use it so the AI produces tables that are both tidy and guaranteed to fit a width limit.

## Why use a tool instead of aligning by hand

Hand-aligning Markdown tables is error-prone: column widths drift, padding is inconsistent, and there is no feedback when a row silently exceeds the terminal or viewer width. The tool does the alignment deterministically and, with `--debug`, reports every offending row by line number so it can be fixed. Formatting and width-checking are separate concerns that the tool handles in one pass.

## Install

Run the bundled installer. It clones the repo, makes the script executable, symlinks it onto your PATH, and verifies it runs.

```bash
bash scripts/install.sh
```

Optional args: `bash scripts/install.sh [clone_dir] [bindir]`. Defaults: clone to `~/.local/share/md-table-formatter`, link to `~/.local/bin`.

From a checkout, `make install` does the same job without the clone (it honours `PREFIX`, `BINDIR`, `MANDIR` and `DESTDIR`, and installs the man page); `make uninstall` removes it, `make test` runs the suite.

**Requirements:** `git` and `perl` (5.26+). The script has no external CPAN dependencies — `strict`, `warnings`, `utf8`, `List::Util` and the built-in Unicode properties used for display width are all part of core Perl, so no `cpan install` step is needed.

Verify after install:

```bash
md-table-formatter --help
```

If `command not found`, the bindir is not on your PATH. Either add it (`export PATH="$HOME/.local/bin:$PATH"`) or call the script by its full path.

## The core workflow (format → check → fix)

This is the proper way to use the tool. Two principles make it work: **always pass a row-width limit**, and **read the report** afterward. Without a width limit the tool happily aligns a table that is far too wide to read; without `--debug` you get no line numbers.

### 1. Format the file in place

The tool reads a file (or stdin) and writes the formatted result to **stdout**. It does not edit files in place, so redirect to a temp file and move it back. Never redirect straight onto the source (`> file.md`) — that truncates the file before it is read.

```bash
md-table-formatter --max-row-width 185 doc.md > doc.md.tmp && mv doc.md.tmp doc.md
```

`--max-row-width 185` is the recommended limit (matches a 185-column terminal and the project's vim integration). Use a smaller value if the target is narrower.

### 2. Check that every row fits

```bash
md-table-formatter --max-row-width 185 --debug doc.md > /dev/null
```

`--debug` explains any overflowing row on stderr in words, with its line, its column and the widths. The run exits 1. Add `--json` to `--debug` for a pretty object with the row cells:

```text
line 3: row 42 chars > limit 20 chars (@)
  line 3 col 2: cell 31 chars, column 4 chars; widening gives 69 chars
  line 1 col 1: cell 4 chars and sets the width
```

- Exit code `0` → every row fits. Done.
- Exit code `1` → at least one row is too wide, contains a bare pipe inside a code span, or a table did not fit `--max-width`. Read the flagged line numbers and fix them (see step 3).
- Exit code `2` → usage or I/O error; nothing was formatted.

### 3. Fix overflowing rows, then re-check

The tool aligns columns; **it does not reflow or wrap cell text.** When a row is too wide, you must edit the content yourself. In the report, the `cell N chars, column M chars` lines tell you which columns overflow. Effective fixes, in order of preference:

- **Merge two columns** into one when they carry the same idea (e.g. `Requirement` + `What it is for` → `Requirement — what it is for`).
- **Shorten the prose** in the wide cells: drop filler words, use `;` instead of a full sentence, abbreviate repeated terms.
- **Drop a column** that is not load-bearing.
- **Split one wide table into two** narrower tables under separate headings.

Then re-run step 1 (re-format) and step 2 (re-check) until exit is `0`.

### Ask before you shorten a table

Shortening is a content change, so it needs the user's consent. Do these
steps in order:

1. Format and check the table first (steps 1 and 2).
2. Shorten only when the table is too large: a row does not fit the width
   limit, or the user says the table is too wide.
3. If the table fits, do not offer shortening. Do not change cell text.
4. If the table is too large, ask the user one clear question: "The table is
   too wide. Do you want me to shorten the long cells with
   `--extract-overflow`? The text stays in the file, below the table."
5. Wait for the answer. Shorten only after the user says yes. If the user
   says no, use the edits in step 3 instead.

Never run `--extract-overflow` on a table that fits. Never shorten without
the user's yes. Say which column you will limit and to what width before you
run the command.

### Quick reference

Format and check:

| Flag                       | What it does                                       |
| ---                        | ---                                                |
| `--max-row-width N` (`-r`) | Row limit. A wider row gets `@` and exit 1.        |
| `--debug`                  | Explains each marked row in words on stderr.       |
| `--json`                   | With `--debug`: each report as a pretty object.    |
| `--completion bash`        | Prints a bash completion script and exits.         |

Fit a wide table:

| Flag                      | What it does                                                |
| ---                       | ---                                                         |
| `--column-width N`, `C=N` | Limits a column to N columns. A wider cell gets `@`.         |
| `--extract-overflow`      | Moves a long cell to a section below the table as ` [ref]`. |
| `--reintegrate`           | Puts the text back and deletes the section.                 |

Output style:

| Flag                          | What it does                                            |
| ---                           | ---                                                     |
| `--style N` (`-s`)            | 0 = Markdown (default). 2 = ASCII, 3/4 = box drawing.   |
| `--separator spaced\|compact` | Delimiter row: `\| --- \|` (default) or `\|---\|`.      |
| `--min-dashes N`              | Minimum dash run and column width. Default 3.           |
| `--align-all` (`-a`)          | Share widths across tables and add columns.             |
| `--align-widths` (`-w`)       | Share widths, keep the column count.                    |

So: format with `--max-row-width`, verify with `--max-row-width --debug`. An overflowing run always exits `1`; `--debug` adds the reason in words, with the line, the column and the widths in chars. `@` is a marker, not table syntax, so a file that contains it will not parse as the same table — fix the content before committing.

## Other operations

**Pipe instead of file** — useful for a quick check or for embedding in a pipeline:

```bash
cat table.md | md-table-formatter --max-row-width 185
```

**Convert TSV to a Markdown table** — handy when pasting spreadsheet output:

```bash
md-table-formatter --from-TSV data.tsv > data.md
# add --TSV-no-header if the first row is data, not a header
```

**Keep a wide table narrow without losing text** — extract the overflow, then
reintegrate when you need the full text back:

```bash
md-table-formatter --extract-overflow --column-width 2=24 doc.md > doc.md.tmp && mv doc.md.tmp doc.md
md-table-formatter --reintegrate doc.md > doc.md.tmp && mv doc.md.tmp doc.md
```

Ask the user before you run this, and only when the table is too large. It
changes the cells, so the user must agree.

The marker is 10 columns: ` [5e715ff]`. The seven hex characters are the start
of the SHA1 of the cell text. The section below the table repeats the short
text and ends with the ref: `### short text [5e715ff]`. Two cells with the same
text share one section, and header cells are never extracted. A column under 10
columns cannot hold the marker, so its cells stay wide and get `@`.

`--reintegrate` reads the ref from the end of each `### ... [ref]` heading and
puts the text back. Reintegration formats the table again: with a width limit
the restored row is marked `@` and exits 1, which is expected because the text
is back and the table is wide.

**Format one table among other text** — the tool passes non-table lines through unchanged, so it is safe to run on a whole document that mixes prose and several tables. It aligns each table independently.

**Escaped pipes and alignment are preserved.** `a \| b` stays one cell, `\\|` is a literal backslash plus a cell boundary, and `:---`/`:---:`/`---:` survive a round trip. GFM tables without a leading pipe are recognised too. The tool does not author tables for you: a bare `|` inside a code span splits the cell, because that is what GFM renderers do. Such a row is marked with `@` and exits `1`; the fix is to write `\|`, which renders as a literal pipe inside the code span.

## Vim integration (for the user)

If the user edits Markdown in vim, the upstream README suggests:

```vim
nnoremap <Leader>at vip:!md-table-formatter --max-row-width 185<CR>
xnoremap <Leader>at :!md-table-formatter --max-row-width 185<CR>
```

## Common mistakes to avoid

- **Forgetting `--max-row-width`.** Without it the tool aligns but never warns, so a 250-column table ships unnoticed. Always pass it.
- **Trusting the `@` marker as formatted output.** `--max-row-width` prepends `@` and exits `1`, but `@` is not valid table syntax. Use `--debug` for the line numbers, then edit the content and re-run.
- **Overwriting the source in place.** `md-table-formatter file.md > file.md` empties the file. Always go through a temp file.
- **Shortening without consent.** `--extract-overflow` changes the table. Ask the user first, and only when the table is too large.
- **Using a non-Markdown style for committed docs.** Styles 1–5 produce box-drawing/ASCII art that is not valid Markdown. Keep `--style 0` (the default) for `.md` files.
- **Running it on the user's live tmux server or production files without a backup.** It only touches the file you name (via stdout), but keep a copy when integrating into a larger edit.

## Script

- `scripts/install.sh` — idempotent installer (clone or update, chmod, symlink, verify). Run it once per environment.
