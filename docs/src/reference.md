# Reference

## Synopsis

```text
md-table-formatter [OPTIONS] [FILE]
```

Read a table from `FILE` or standard input. Write the result to standard
output. The program never edits a file in place.

## Options

| Option | Alias | Value | Meaning |
| --- | --- | --- | --- |
| `--style` | `-s` | 0–6 | Output style. Default 0. |
| `--align-all` | `-a` | | Share widths and add missing columns. |
| `--align-widths` | `-w` | | Share widths, keep the column count. |
| `--max-width` | `-m` | N | Whole-table limit. Default 10000. |
| `--max-row-width` | `-r` | N | Row limit. Default 10000. |
| `--column-width` | | N or C=N | Limit every column, or column C, to N characters. |
| `--debug` | | | Explain each marked row in words on stderr. |
| `--json` | | | With `--debug`: print each report on stderr as pretty JSON. |
| `--completion` | | bash | Print a bash completion script. |
| `--separator` | | spaced, compact | Delimiter row style. Default spaced. |
| `--min-dashes` | | N | Minimum dashes in a style 0 cell, and minimum column width. Default 3. |
| `--extract-overflow` | | | Shorten wide body cells to ` [ref]`. |
| `--reintegrate` | | | Put the text back and drop the used sections. |
| `--no-top` | | | No top border line. |
| `--no-bottom` | | | No bottom border line. |
| `--no-sides` | | | No side border characters. |
| `--from-TSV` | | | Convert tab-separated input. |
| `--TSV-no-header` | | | The first TSV line is data, not a header. |
| `--help` | `-h` | | Print the usage summary and exit 0. |

`--column-width` may be repeated: `--column-width 2=12 --column-width 4=30`.
A later value for the same column wins.

## Styles

| N | Name | Valid Markdown |
| --- | --- | --- |
| 0 | Markdown | yes |
| 1 | Asciio | no |
| 2 | ASCII | no |
| 3 | Light box-drawing | no |
| 4 | Heavy box-drawing | no |
| 5 | Spaces only | no |
| 6 | Horizontal lines | no |

Style 0 never prints top or bottom border lines, because those lines are not
part of a GFM table.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Formatted, nothing marked. |
| 1 | A row got `@`, or a table did not fit `--max-width` and was passed through. |
| 2 | Usage or I/O error. Nothing is formatted. |
| 3 | Reserved for non-portable output. |

## The `@` marker

A marked row gets `@` before its leading pipe. The exit code is 1. `@` is not
table syntax, so a marked file is not a valid table until the cause is fixed.
`--debug` names the line, the column and the widths:

```text
line 3: row 42 chars > limit 20 chars (@)
  line 3 col 2: cell 31 chars, column 4 chars; widening gives 69 chars
  line 1 col 1: cell 4 chars and sets the width
```

## Widths

The width of a cell is its display width:

- a normal character counts as 1;
- an East Asian Wide or Fullwidth character counts as 2;
- a combining mark, a zero-width space, a zero-width joiner and a variation
  selector count as 0;
- `\|` counts as 2 source columns, backslash and pipe.

A cell can render narrower than it is written: escapes collapse, `<br>` is
removed, and backticks, `**`, `*` and `_` markers are not printed. The reports
use the written width, because that is what sets the column size.

## Extraction details

- Marker: one space, `[`, seven lowercase hex characters, `]`. Ten columns.
- Ref: the first seven characters of the SHA1 of the UTF-8 bytes of the full
  cell text.
- Heading: `### ` followed by the short text that is in the cell, a space, and
  the ref in brackets.
- Body: the full cell text, on one line, after one blank line.
- A cell with no room for text holds only the marker, `[ref]`. The heading is
  then `### [ref]`. Reintegration still finds it by the ref at the end.
- Only body cells are extracted, never header cells.
- The cut order: after a punctuation mark that a space follows (`.` `;` `:`
  `,`), else at the last space, else at the last column that fits.
- The cut never splits a code span, a link target, or a backslash-pipe pair.
- A column under 10 columns cannot hold the marker. Its cells are not
  shortened.
- `--column-width` alone does not extract. It marks a wide cell with `@` and
  exits 1. Add `--extract-overflow` to move the text out.
- Two cells with the same text share one section.
- One section per ref per document.

## Reintegration details

- A section is a `###` heading that ends with `[` and seven lowercase hex
  characters and `]`.
- The ref is read from the end of the heading.
- The section body ends at the first blank line or the next heading.
- Lines in the body are joined with one space.
- A marker with no section is reported on stderr and kept.
- A section with no body, or two sections with one ref, exits 1 with no
  standard output.
- The restored table is formatted at its natural width.

## Delimiter floor

Under style 0 a column is never narrower than `max(3, --min-dashes)`. This
keeps the delimiter row renderable. The other styles fill the border and size a
column to its content, so their floor is 1. When you set `--min-dashes N`,
every style keeps a column at least N wide.

## Files

| Path | Contents |
| --- | --- |
| `md-table-formatter` | the program |
| `Makefile` | test, build, install and book targets |
| `man/md-table-formatter.md` | the man page source |
| `man/md2man.pl` | the man page converter |
| `README.md` | the short guide |
| `docs/` | this book |
| `use_as_skill/` | the AI skill and its installer |
| `t/` | the test suite |
