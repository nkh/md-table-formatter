# Troubleshooting

## A row starts with `@`

The row is marked. There are three causes:

- the row is wider than `--max-row-width`;
- a cell is wider than its column, for example after a `--column-width` limit;
- a pipe sits inside a code span and split the cell.

`--debug` explains the mark in words: the line number, the column and the
widths. Add `--json` to `--debug` to get the same report as a pretty JSON
object, with the cells of the row.

```bash
md-table-formatter -r 185 --debug doc.md > /dev/null
```

```text
line 4: row 187 chars > limit 185 chars (@)
  line 4 col 1: cell 26 chars, column 9 chars; widening gives 204 chars
  line 3 col 2: cell 154 chars and sets the width
```

The marker can sit on a short row. A long row above it can fill a column, and
then the short row has no room to widen its own column. See
[Width limits and checks](width.md#why-a-short-row-can-be-marked).

Fix the content, then run the formatter again. `@` is not table syntax; a file
with `@` at the start of a row is not a valid Markdown table.

## The table did not change

The input was not recognised as a table. Check these points:

- the line starts with `|`, or a delimiter row follows the header;
- the delimiter row has `---` in every cell;
- there is no blank line between the header and the delimiter row.

A table inside a fenced code block is still a table to this tool. It does not
parse Markdown blocks; it looks at lines.

## The table is still too wide

The tool never wraps cell text. A cell stays on one line. Use one of these:

- `--extract-overflow --column-width C=N` to move long cell text below the
  table;
- edit the text, drop a column, or split the table in two;
- `--max-width` only reports the problem; it does not shorten the table.

## A table is printed unchanged and no row has `@`

The table is wider than `--max-width`. The tool prints it as it was read and
exits 1. It adds no `@`, because it does not touch the table. Add `--debug` to
see the table width and the limit:

```text
line 1: table 187 chars > limit 185 chars; unchanged
```

## `--extract-overflow` made no section

- The table fits. No cell is wider than its column, so nothing is shortened.
- The column is narrower than 10 columns, so the marker cannot fit. Give it a
  width of 10 or more.
- The table is over `--max-width`, so it was printed as it was read.
- The marker already has a section, so a second run adds nothing.

## A marker is left in the text

The section is missing, or its ref is wrong. The tool writes:

```text
md-table-formatter: no section for [5e715ff]
```

A ref may be wrong after an edit. Put the section back, or remove the marker by
hand.

## `--reintegrate` exits 1 and prints nothing

Two cases:

- a section has no text; add a body;
- two sections use the same ref; remove or merge one of them.

## `--reintegrate` marks a row with `@`

That is normal. The full text is back, so the row is too wide for the limit.
Use `--extract-overflow` again, or keep the wide table.

## Exit code 2

A usage or I/O error. The message on standard error names the problem:

- an unknown option;
- a value that is not a number, or a `--column-width` value of 0;
- an input file that cannot be read;
- `--extract-overflow` and `--reintegrate` used together.

Nothing is formatted when the exit code is 2.

## The shell emptied my file

`md-table-formatter file.md > file.md` truncates the file before the tool reads
it. Always use a temporary file:

```bash
md-table-formatter file.md > file.md.tmp && mv file.md.tmp file.md
```

## The output is not valid Markdown

Styles 1 to 6 are for terminal display. Only style 0 is valid GFM. Check the
style before you save a file:

```bash
md-table-formatter -s 0 doc.md > doc.md.tmp && mv doc.md.tmp doc.md
```

## A wide character shifts the columns

A character from a wide East Asian script needs two columns on the screen. The
formatter counts the display width, not the number of characters. If a viewer
uses a different font, its widths can differ. Use a monospace font.

## A path with spaces fails

Quote the path:

```bash
md-table-formatter "my notes.md"
```
