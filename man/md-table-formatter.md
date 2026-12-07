% title: md-table-formatter
% section: 1
% date: 2026-12-07
% source: md-table-formatter
% manual: User Commands

# NAME

md-table-formatter - align and width-check Markdown pipe tables

# SYNOPSIS

**md-table-formatter** [*OPTIONS*] [*FILE*]

# DESCRIPTION

**md-table-formatter** reads Markdown pipe tables from *FILE* or standard
input, aligns their columns, and writes the result to standard output. Text
that is not part of a table is passed through unchanged, so the program is safe
to run on a whole document that mixes prose and several tables.

Tables are parsed as GitHub Flavored Markdown (GFM) tables. A table starts at
a line with a leading pipe, or at a header line without one that is followed by
a delimiter row. Leading and trailing pipes are optional. Alignment markers
(**:---**, **:---:** and **---:**) are parsed and written back in the same
form.

Only the backslash escape is special when splitting cells: a pipe is a cell
boundary unless it is preceded by an odd number of backslashes. Cells are split
before inline parsing, exactly as in GFM, so a bare pipe inside a code span
still separates two cells; write `\|` to keep a literal pipe in a cell. Escaped
pipes are preserved as written.

The program formats; it does not rewrite content. Wide cells are never wrapped
or shortened. Problems are reported by marking the offending row with a **@**
prefix (and exit status 1), or, with **--check-width**, by a JSON line on
standard error.

Widths are display widths: East Asian Wide and Fullwidth characters count as
two columns, combining marks and zero-width joiners as zero, and an escaped
pipe as two source columns (backslash and pipe).

# OPTIONS

## Style

**--style** *N*, **-s** *N*
: Select the output style. The default is 0.

- **0** - Markdown (valid GFM; the only style suitable for `.md` files).
- **1** - Asciio.
- **2** - ASCII, using `+`, `-` and `|`.
- **3** - Light box-drawing characters (Unicode).
- **4** - Heavy box-drawing characters (Unicode).
- **5** - Minimal, spaces only.
- **6** - Horizontal lines only.

Styles 1 to 6 are intended for terminal display; their output is not valid
Markdown. Style 0 never prints top or bottom border lines.

## Cross-table alignment

**--align-all**, **-a**
: Align every table in the document on the same column widths: each column
gets the widest width found for that column position anywhere in the document.
A table that has fewer columns than the widest table is padded out with empty
columns to the widest table's column count.

**--align-widths**, **-w**
: Like **--align-all**, but never add columns: each table keeps its own column
count while sharing the global column widths it has room for.

If both **-a** and **-w** are given, the one that appears later on the command
line wins.

## Width limits and checking

**--max-width** *N*, **-m** *N*
: Maximum width of a formatted table, in display columns. Default: 10000. A
table that would be wider is printed unformatted, exactly as it was read, and
the exit status is 1.

**--max-row-width** *N*, **-r** *N*
: Maximum width of a single formatted row, in display columns. Default: 10000.
A row that does not fit is printed with **@** prepended and the exit status is
1. A cell wider than its column (for example after a **--column-width** cap) is
marked the same way.

**--check-width**, **-c**
: Also report every marked row on standard error as one JSON object per line.
See **DIAGNOSTICS**.

## Column widths

**--column-width** *N*
: Cap every column at *N* characters.

**--column-width** *C=N*
: Cap column *C* (1-based) at *N* characters.

**--column-width** *C=N,D=M*
: Cap several columns in one argument. The option may be repeated, and later
values for a column override earlier ones.

A cap only narrows a column; it never widens one. Because cell text is never
wrapped, a cell wider than its capped column overflows, is marked with **@**,
and makes the exit status 1. A cap is never applied below the delimiter floor,
which is max(3, **--min-dashes**), so the delimiter row always stays
renderable. Caps apply to header cells too.

## Delimiter row

**--separator** *MODE*
: Style of the Markdown delimiter row: **spaced** (the default, **| --- |**)
or **compact** (**|---|**).

**--min-dashes** *N*
: Minimum number of dashes in a delimiter cell. Default: 3. This also raises
the minimum column width, so a value above 3 makes columns at least that wide.

## Borders

**--no-top**
: Do not print the top border line.

**--no-bottom**
: Do not print the bottom border line.

**--no-sides**
: Do not print the side border characters.

With style 0, which has no border lines, **--no-sides** drops the outer pipes
(the result is still a valid GFM table) and the other two options change
nothing. With styles 1 to 6 they remove the named borders.

## TSV input

**--from-TSV**
: Convert tab-separated input to Markdown tables. The first input line is used
as the header unless **--TSV-no-header** is given. Fields may be quoted: a
doubled quote inside a quoted field becomes one quote, and a tab inside any
field becomes a space, since a table cell cannot contain a tab. Backslashes and
pipes in the data are escaped so the resulting table parses correctly.

**--TSV-no-header**
: With **--from-TSV**, treat the first line as data instead of a header.

## Help

**--help**, **-h**
: Print a short usage summary and exit with status 0.

# DIAGNOSTICS

A marked row is prefixed with **@** in the output. The marker is not table
syntax: while it is present the row is not a valid table row, so fix the cause
and run the formatter again. The exit status is 1 for any marked row.

A row is marked in three cases:

- the formatted row is wider than **--max-row-width**;
- a cell is wider than its column, which can happen after a **--column-width**
cap because cell text is never wrapped;
- an unescaped pipe appears inside a code span. GFM splits that row into more
cells than the author intended; write the pipe as `\|` to keep it in the cell.

With **--check-width**, each marked row also produces one JSON object per line
on standard error. A width problem reports the input line number, the computed
column widths, the display width of each cell, and the width each cell renders
at:

```json
{"line": 3, "column_widths": [16, 9], "cells_widths": [16, 23], "cells_rendered_widths": [16, 23]}
```

The rendered width collapses escapes, removes `<br>` and strips emphasis and
code markers, so it shows what a reader actually sees. A pipe inside a code
span reports:

```json
{"line": 3, "pipe_in_code_span": true}
```

A row that is both too wide and contains such a pipe produces both objects.

# EXIT STATUS

**0**
: Everything was formatted and nothing was marked.

**1**
: A row was marked with **@**, or a table did not fit **--max-width** and was
passed through unchanged.

**2**
: Usage or I/O error: an unknown option, a malformed option value, or an input
file that cannot be read. Nothing is formatted.

**3**
: Reserved for non-portable output.

# EXAMPLES

Format a file, limiting every row to 185 display columns:

```text
md-table-formatter -r 185 doc.md > doc.md.tmp && mv doc.md.tmp doc.md
```

Check a document in a script without modifying it; the JSON explains each
marked row:

```text
md-table-formatter -r 185 -c doc.md > /dev/null
```

Format a single table from standard input for terminal display:

```text
cat table.md | md-table-formatter -s 2
```

Cap the second column and use the compact delimiter row:

```text
md-table-formatter --column-width 2=12 --separator compact table.md
```

Align two tables that have different column counts, sharing widths but adding
no columns:

```text
md-table-formatter --align-widths tables.md
```

Share the widths and pad the narrower table out to the wider table's column
count:

```text
md-table-formatter --align-all tables.md
```

Convert spreadsheet output:

```text
md-table-formatter --from-TSV data.tsv > data.md
```

# LIMITATIONS

Cell text is never wrapped or shortened; a table that is too wide stays too
wide until its content is edited.

Styles 1 to 6 produce box-drawing or ASCII art that is not valid Markdown. Use
the default style 0 for files.

A bare pipe inside a code span splits the cell, because that is what GFM
renderers do. The row is marked so the author can write `\|` instead.

Output containing a **@** marker is not valid Markdown until the marked row is
fixed.

# SEE ALSO

**markdown**(7), the GitHub Flavored Markdown specification
([https://github.github.com/gfm/](https://github.github.com/gfm/)).
