# md-table-formatter

Formats markdown tables read from stdin or FILE and outputs to stdout.

## Installation

```bash
make            # list the targets
make test       # run the test suite (prove -l t)
make check      # syntax-check the program
make man        # render the generated man page as text
sudo make install    # install the program and its man page
sudo make uninstall  # remove them again
```

`make install` honours `PREFIX` (default `/usr/local`), `BINDIR`, `MANDIR` and
`DESTDIR`. The man page is generated from `man/md-table-formatter.md` by
`man/md2man.pl` and installed as `md-table-formatter.1`. It documents every
option, exit code and diagnostic:

```bash
man md-table-formatter
```

## Usage

```text
    md-table-formatter [OPTIONS] [FILE]
```

## Options

```text
Options:
  --style|s N              table style
                           0 = Markdown (default)
                           1 = Asciio
                           2 = ASCII (+, -, |)
                           3 = Light box-drawing (Unicode)
                           4 = Heavy box-drawing (Unicode)
                           5 = Minimal (spaces only)
                           6 = horizontal lines only

  --align-all|a            align columns across all tables in the document
  --align-widths|w         like --align-all, but do not add columns to tables
                           that have fewer
  --max-width|m N          maximum table width
  --max-row-width|r N      maximum row width; rows that do not fit are prefixed
                           with '@' and the exit code is 1
  --column-width N         cap every column at N characters
  --column-width C=N       cap column C (1-based) at N characters
  --column-width C=N,D=M   several columns in one argument (repeatable)
  --separator MODE         markdown delimiter row: spaced (default, "| --- |")
                           or compact ("|---|")
  --min-dashes N           minimum number of dashes in a delimiter cell (default 3)
  --check-width|c          report overflowing rows on stderr as JSON
  --no-top                 no top line
  --no-bottom              no bottom line
  --no-sides               no side lines
  --from-TSV               convert from TSV format to markdown table
  --TSV-no-header          do not treat the first line as a header when converting from TSV
  --help|h                 show this help message
```

## Arguments

```text
  FILE             Input file (reads from stdin if not specified)
```

## Exit codes

| Code | Meaning                                                                                                                          |
| ---  | ---                                                                                                                              |
| 0    | formatted, nothing marked                                                                                                        |
| 1    | a row was marked with `@` (too wide, or a bare pipe in a code span), or a table was too wide for `--max-width` and printed as is |
| 2    | usage or I/O error                                                                                                               |
| 3    | reserved for non-portable output                                                                                                 |

`--max-row-width` alone exits `1` when it marks a row; `--check-width` adds the
JSON diagnostic on stderr.

## Input

*md-table-formatter* formats Markdown pipe tables. A table either starts with a
leading `|`, or is a GFM table without one, as long as a delimiter row follows
the header:

```text
Name | Description
--- | ---
alpha | beta
```

A row may have fewer cells than the header (it is padded) or more (the table
grows the extra columns). Empty columns get a minimum width of 3 so the
delimiter row stays renderable.

## What is preserved

Escaped pipes stay in their cell, and only the backslash escape is special.
Cells are split before inline parsing, exactly as in GFM:

* `a \| b` — one cell, written back unchanged.
* `a \\| b` — the even backslashes are literal, so this is two cells: `a \\`
  and `b`.
* `` `a|b` `` — two cells, because GFM splits before it looks at code spans.
  Write `` `a\|b` `` if you want one cell. The row is marked with `@` and the
  exit code is 1, so the mistake does not pass silently.
* `&#124;` — left alone; it already renders as a pipe.
* `:---`, `:---:`, `---:` — parsed and written back as alignment markers.

Cell widths are display widths: East Asian Wide/Fullwidth characters count as
two columns, combining marks as zero, and `\|` as two source columns.

## Output

Non-table lines are printed as is, tables are formatted. Both are written to
stdout.

If `--max-width` is exceeded, the table is printed as is and the exit code is 1.

If `--max-row-width` is exceeded, the row is printed with `@` prepended and the
exit code is 1. `@` is a marker, not valid table syntax; it makes the output
non-reflowable, so prefer `--check-width` in scripts.

The same marker flags a row that contains a bare `|` inside a code span. GFM
splits the row before it parses the code span, so the cell is almost never what
the author meant; the tool keeps that behaviour and asks you to write `\|`
instead of silently rewriting your text.

With `--check-width`, overflowing rows are also reported on stderr:

```json
{"line": 3, "column_widths": [16, 9], "cells_widths": [16, 23], "cells_rendered_widths": [16, 23]}
```

`line` is the input line number, `column_widths` the computed column widths,
`cells_widths` the display width of each cell, and `cells_rendered_widths` the
width each cell renders at (escapes collapsed, `**`/backticks stripped).

A bare pipe inside a code span is reported separately, because there is no
width problem to describe:

```json
{"line": 3, "pipe_in_code_span": true}
```

A row that is both too wide and has such a pipe produces both objects.

## Column width caps

`--column-width` caps a column below its natural width. This tool does not wrap
cell text, so a cell that is wider than its capped column overflows, gets the
`@` marker and makes the exit code 1. A cap never goes below the delimiter
floor (`max(3, --min-dashes)`), and it applies to header cells too.

```text
$ printf '| Name | Description |\n|---|---|\n| a | a long description |\n' | md-table-formatter --column-width 2=8
@| Name | Description |
| ---  | ---      |
@| a    | a long description |
```

`--column-width 2=12,4=30` sets several columns; `--column-width 20` sets the
global cap. Under `--align-all` the caps apply to every table.

## Delimiter row style

The default delimiter row is spaced, `| --- |`. `--separator compact` fills the
cell with dashes, `|---|`:

```text
$ md-table-formatter --separator compact table.md
| Operation                    | Bg    |
|------------------------------|-------|
| Edit selected element        | douck |
```

`--min-dashes 5` widens the dash run and raises the minimum column width.

## Vim integration

```vim
nnoremap <Leader>at vip:!md-table-formatter --max-row-width 185<CR>
xnoremap <Leader>at :!md-table-formatter --max-row-width 185<CR>
```

## AI Skills integration

There is an example skill, and how to install it, in the `use_as_skill` directory.

## CLI Examples

```bash
  cat table.md | md-table-formatter -s 2

  md-table-formatter -s 1 --align-all table.md

  md-table-formatter --column-width 2=12 --separator compact table.md

  md-table-formatter --from-TSV data.tsv
```

## Styles

Input:

```text
| Operation              | Bg     | 
| -----------                  | -----   |
| Edit selected element | douck |
| Add to selection                    | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |
```

Style 0 with no top nor bottom:

```text
| Operation                    | Bg    |
| ---                          | ---   |
| Edit selected element        | douck |
| Add to selection             | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |
```

Default style (1):

```text
. ---                          - ---   .
| Operation                    | Bg    |
| ---                          | ---   |
| Edit selected element        | douck |
| Add to selection             | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |
' ---                          - ---   '
```

Style 4, no top nor bottom:

```text
║ Operation                    ║ Bg    ║
╠ ═══                          ╬ ═══   ╣
║ Edit selected element        ║ douck ║
║ Add to selection             ║ C00-1 ║
║ Quick link                   ║ 0A0-1 ║
║ Duplicate elements           ║ 0AS-1 ║
║ Insert flex point (in arrow) ║ CA0-1 ║
```

## Multiple tables and extra text

Input:

```text
# text that is not in a table will be passed back as is

| Operation               | Bg      |
| -----------                  | -----   |
| Edit selected element | douck |
| Add to selection                    | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |

| Operation                    | Binding        |extra|
| -----------                  | ---------      ||
| Edit selected element | double-click  |
| Add to selection             | C00-button-1 |a
| Quick link                   | 0A0-button-1 ||
| Duplicate elements              | 0AS-button-1 ||
| Insert flex point (in arrow) | CA0-button-1 ||
```

Output:

```text
# text that is not in a table will be passed back as is

. ---                          - ---   .
| Operation                    | Bg    |
| ---                          | ---   |
| Edit selected element        | douck |
| Add to selection             | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |
' ---                          - ---   '

. ---                          - ---          - ---   .
| Operation                    | Binding      | extra |
| ---                          | ---          | ---   |
| -----------                  | ---------    |       |
| Edit selected element        | double-click |       |
| Add to selection             | C00-button-1 | a     |
| Quick link                   | 0A0-button-1 |       |
| Duplicate elements           | 0AS-button-1 |       |
| Insert flex point (in arrow) | CA0-button-1 |       |
' ---                          - ---          - ---   '
```

## Aligned tables

With `--align-all`, every table gets the widest column widths of the whole
document, and a table with fewer columns is padded out to the widest table's
column count. `--align-widths` (`-w`) shares the widths but does not add
columns: a two-column table next to a four-column one gets the wider first two
columns and keeps two columns.

```text
# text that is not in a table will be passed back as is

. ---                          - ---          - ---   .
| Operation                    | Bg           |       |
| ---                          | ---          | ---   |
| Edit selected element        | douck        |       |
| Add to selection             | C00-1        |       |
| Quick link                   | 0A0-1        |       |
| Duplicate elements           | 0AS-1        |       |
| Insert flex point (in arrow) | CA0-1        |       |
' ---                          - ---          - ---   '

. ---                          - ---          - ---   .
| Operation                    | Binding      | extra |
| ---                          | ---          | ---   |
| -----------                  | ---------    |       |
| Edit selected element        | double-click |       |
| Add to selection             | C00-button-1 | a     |
| Quick link                   | 0A0-button-1 |       |
| Duplicate elements           | 0AS-button-1 |       |
| Insert flex point (in arrow) | CA0-button-1 |       |
' ---                          - ---          - ---   '
```

## Tests

```bash
make test       # the same as prove -l t
```

The suite is four files: `t/golden.t` (byte-exact fixtures plus an idempotency
rerun), `t/exit.t` (exit codes, the `@` marker and the JSON diagnostics),
`t/align.t` (`--align-all` versus `--align-widths`) and `t/gfm.t`.

It covers escaped pipes, backslash parity, code-span pipes, alignment
round-trips, CJK and combining-mark widths, tables without a leading pipe,
empty and extra cells, the code-span pipe warning, TSV escaping, column caps,
the delimiter styles, multi-table documents under `-a`, `-w`, `-a -w` and
`-w -a` (the later flag wins), the `--max-width` measurement and the exit codes.

`t/gfm.t` re-reads every formatted table with a small GFM parser of its own
and checks that it yields the same cells as the input, so a formatting change
cannot silently alter what the table says. It needs nothing beyond Perl:

```bash
prove -l t/gfm.t
```
