% title: md-table-formatter
% section: 1
% date: 2026-12-13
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
or shortened, except with **--extract-overflow**, which moves their text into a
section below the table. Problems are reported by marking the offending row with a **@**
prefix (and exit status 1), or, with **--debug**, in words on standard error.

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
the exit status is 1. No row is marked with **@**. With **--debug**, the width
of the table and the **--max-width** value that formats it are reported too.

**--max-row-width** *N*, **-r** *N*
: Maximum width of a single formatted row, in display columns. Default: 10000.
A row that does not fit is printed with **@** prepended and the exit status is
1. A cell wider than its column (for example after a **--column-width** limit)
is marked the same way.

**--json**
: Print each report on standard error as a pretty JSON object. This includes a
marked row, a cell wider than its column, a table that **--max-width** passes
through, and a pipe in a code span. Every width is a char count. **--json**
alone prints nothing; with **--debug**, it replaces the words with JSON. It
changes no output and no exit status. See **DIAGNOSTICS**.

**--debug**
: Explain every marked row on standard error in plain words. Each message gives
the line and the column, and every number carries the unit *chars*. It names
the cell that filled a column and what widening a column would do. It changes
no output and no exit status. A column width limit that caused the mark is
named too.

## Long cell extraction

**--extract-overflow**
: Shorten every body cell that is wider than its column and move its text to a
section below the table. No text is lost, and the table stays narrow. This
option changes the cell text, so agree with the author before you use it, and
use it only when the table is too large for its target.

A shortened cell keeps the start of its text and gets a marker of exactly ten
columns: one space, **[**, seven lowercase hex characters and **]**. The seven
characters are the first seven of the SHA1 of the full cell text. The same
text always gets the same ref.

The full text is written once below the table, in a section. The heading
repeats the text that is now in the cell and ends with the ref:

```text
| Name | Note             |
| ---  | ---              |
| a    | a long [5e715ff] |

### a long [5e715ff]

a long description of the thing
```

The heading is the cell text, with the same marker at the end. A reader can go
from the cell to the section, and **--reintegrate** can go back.

The cut falls after the last **.**, **;**, **:** or **,** that a space follows,
else at the last space, else at the last column that fits. The cut never lands
inside a code span, inside the target of a link (**]\( ... \)**), or between a
backslash and a pipe. Trailing spaces and a dangling backslash are removed.
Header cells are never extracted.

A column narrower than ten columns cannot hold the marker: its cells stay
whole, are marked with **@** and the exit status is 1. A column of exactly ten
columns holds the marker alone, and the heading is then **### [ref]**. Two cells with the same
text share one section. A table that **--max-width** prints unformatted gets no
section, and **--max-width** alone never shortens a table: it prints a table
that is too wide as it is and exits with status 1. **--column-width** decides
the columns.

Input:

```text
| Item | Note |
| --- | --- |
| coffee beans | the dark roast from the corner shop |
| olive oil | one large tin, not the glass bottle |
```

Command and output:

```text
md-table-formatter --extract-overflow --column-width 2=22 items.md

| Item         | Note                   |
| ---          | ---                    |
| coffee beans | the dark [7136318]     |
| olive oil    | one large [b8f3364]    |

### the dark [7136318]

the dark roast from the corner shop

### one large [b8f3364]

one large tin, not the glass bottle
```

A plan table with a wider column:

```text
| Day | Plan |
| --- | --- |
| Monday | Train to the coast, walk to the old harbour |
| Tuesday | Museum in the morning, market after lunch |
```

```text
md-table-formatter --extract-overflow --column-width 2=26 plan.md

| Day     | Plan                       |
| ---     | ---                        |
| Monday  | Train to the [8e812f1]     |
| Tuesday | Museum in the [3f8c90b]    |

### Train to the [8e812f1]

Train to the coast, walk to the old harbour

### Museum in the [3f8c90b]

Museum in the morning, market after lunch
```

**--reintegrate**
: Put the text back. A section is a **###** heading whose line ends with **[**,
seven lowercase hex characters and **]**. The ref is read from the end of the
heading. Every cell that ends in ** [ref]** takes the body of the section with
that ref, and a section that is used is deleted.

The body is the text after the heading, up to the first blank line or the next
heading. Lines in the body are joined with one space. The body may be edited
before reintegration; the text as it is then goes into the cell.

The table is formatted again at its natural width, so the restored row is wide
again. With **--max-row-width** the restored row is marked with **@** and the
exit status is 1; that is expected.

A marker with no section is reported on standard error and left in place. A
section with no text, or two sections with the same ref, stops the run with
exit status 1 and no output. The two options are exclusive.

## Column widths

**--column-width** *N*
: Limit every column to *N* characters.

**--column-width** *C=N*
: Limit column *C* (1-based) to *N* characters.

**--column-width** *C=N,D=M*
: Limit several columns in one argument. The option may be repeated, and later
values for a column override earlier ones.

The limit only makes a column narrower; it never makes one wider. Because cell
text is never wrapped, a cell wider than its column overflows, is marked with
**@**, and makes the exit status 1. The limit is never applied below the
delimiter floor. Under style 0 the floor is max(3, **--min-dashes**), so the
delimiter row stays renderable. The other styles fill the border and size a
column to its content, so their floor is 1. When you set **--min-dashes** *N*,
every style keeps a column at least N wide. The limit applies to header cells
too.

## Delimiter row

**--separator** *MODE*
: Style of the Markdown delimiter row: **spaced** (the default, **| --- |**)
or **compact** (**|---|**).

**--min-dashes** *N*
: Minimum number of dashes in a style 0 delimiter cell. Default: 3. This also
sets a minimum column width for every style, so a value above 3 makes columns
at least that wide. Styles 1 to 6 fill the border of each cell, so the frame
stays closed.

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

**--completion** *SHELL*
: Print a completion script for *SHELL* on standard output and exit with status
0. Only **bash** is supported. Save the output in the bash completion directory:

```text
md-table-formatter --completion bash > ~/.local/share/bash-completion/completions/md-table-formatter
```

**--help**, **-h**
: Print a short usage summary and exit with status 0.

# DIAGNOSTICS

A marked row is prefixed with **@** in the output. The marker is not table
syntax: while it is present the row is not a valid table row, so fix the cause
and run the formatter again. The exit status is 1 for any marked row.

A row is marked in three cases:

- the formatted row is wider than **--max-row-width**;
- a cell is wider than its column, which can happen after a **--column-width**
limit because cell text is never wrapped;
- an unescaped pipe appears inside a code span. GFM splits that row into more
cells than the author intended; write the pipe as `\|` to keep it in the cell.

With **--debug**, each marked row is also explained on standard error, in
words:

```text
line 3: row 42 chars > limit 20 chars (@)
  line 3 col 2: cell 31 chars, column 4 chars; widening gives 69 chars
  line 1 col 1: cell 4 chars and sets the width
```

The first line names the row, its size and the limit. Each line below it names
one column: the cell size, the column size, and the row size if the column grew.
A line that says "sets the width" names the cell that filled the column. A pipe
inside a code span reports:

```text
a pipe inside a code span split the cell on line 3; write \| in the code span
```

A row that is both too wide and contains such a pipe prints both reports.

With **--json**, the report is a pretty object with a *line*, a *cause* and a
*message*, plus the fields for that cause. A marked row carries *row_width*,
*row_limit* and *columns*. Each column object has *index*, *text*, *cell_width*
and *column_width*, and when they apply *row_width_if_widened*, *width_set_by*
and *limited_by*. A table that **--max-width** passes through carries
*table_width* and *table_limit*. The *message* repeats the words that
**--debug** prints.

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

Check a document in a script without modifying it; each marked row is
explained on standard error:

```text
md-table-formatter -r 185 --debug doc.md > /dev/null
```

Format a single table from standard input for terminal display:

```text
cat table.md | md-table-formatter -s 2
```

Limit the second column and use the compact delimiter row:

```text
md-table-formatter --column-width 2=12 --separator compact table.md
```

Keep a wide table narrow: move the long cells to sections below it.

```text
md-table-formatter --extract-overflow --column-width 2=26 travel.md
```

Put the text back and remove the sections:

```text
md-table-formatter --reintegrate travel.md
```

The sixteen examples in `t/golden/extract/` each have an `.in`, an `.args` and
an `.out` file, so you can run one by hand.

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

Cell text is never wrapped. A table that is too wide stays too wide until its
content is edited, or until **--extract-overflow** moves the long cells to
sections (see **--extract-overflow**).

Styles 1 to 6 produce box-drawing or ASCII art that is not valid Markdown. Use
the default style 0 for files.

A bare pipe inside a code span splits the cell, because that is what GFM
renderers do. The row is marked so the author can write `\|` instead.

Output containing a **@** marker is not valid Markdown until the marked row is
fixed.

# FILES

**md-table-formatter**
: the program.

**man/md-table-formatter.md**
: this page, as Markdown source.

**man/md2man.pl**
: converts the Markdown source to roff.

**docs/**
: the mdBook guide, with a chapter for every option and many worked
examples. Build it with **mdbook build docs**.

**t/**
: the test suite. **t/golden/extract/** holds one runnable extraction example
per topic, each with an **.in**, an **.args** and an **.out** file.

# SEE ALSO

**markdown**(7), the GitHub Flavored Markdown specification
([https://github.github.com/gfm/](https://github.github.com/gfm/)).
