# md-table-formatter

Formats markdown tables read from stdin or FILE and outputs to stdout.

## Installation

```bash
make            # list the targets
make test       # run the test suite (prove -l t)
make check      # syntax-check the program
make man        # render the generated man page as text
make book       # build the documentation book
make serve      # serve the book on http://localhost:3000
make open       # build the book and open it
make clean      # remove build/ and docs/book/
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
  --column-width N         limit every column to N characters
  --column-width C=N       limit column C (1-based) to N characters
  --column-width C=N,D=M   several columns in one argument (repeatable)
  --separator MODE         markdown delimiter row: spaced (default, "| --- |")
                           or compact ("|---|")
  --min-dashes N           minimum dashes in a delimiter cell and minimum column width (default 3)
  --debug                  explain each marked row on stderr
  --json                   with --debug, print each report as pretty JSON
  --completion bash        print a bash completion script and exit
  --extract-overflow       shorten a cell wider than its column to " [ref]" and
                           write the full text in a section below the table
  --reintegrate            put the text back into the cells and drop the sections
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

| Code | Meaning                                                  |
| ---  | ---                                                      |
| 0    | formatted, nothing marked                                |
| 1    | a row got `@`, or a table passed `--max-width` unchanged |
| 2    | usage or I/O error                                       |
| 3    | reserved for non-portable output                         |

A row gets `@` when it is too wide, has a bare pipe in a code span, or holds a
cell wider than its `--column-width` limit.

`--max-row-width` alone exits `1` when it marks a row; `--debug` adds the
report on stderr. A table over `--max-width` is printed unchanged and
exits `1`; `--debug` explains it in words. With `--debug`, `--json` prints the
same report as a pretty JSON object with the row cells.

## Input

*md-table-formatter* formats Markdown pipe tables. A table either starts with a
leading `|`, or is a GFM table without one, as long as a delimiter row follows
the header:

```text
| Name  | Description |
| ---   | ---         |
| alpha | beta        |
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

With `--reintegrate`, a bad section (no text, or two sections with one ref)
stops the run with exit 1 and nothing on stdout.

If `--max-row-width` is exceeded, the row is printed with `@` prepended and the
exit code is 1. `@` is a marker, not valid table syntax; it makes the output
non-reflowable, so prefer `--debug` in scripts.

The same marker flags a row that contains a bare `|` inside a code span. GFM
splits the row before it parses the code span, so the cell is almost never what
the author meant; the tool keeps that behaviour and asks you to write `\|`
instead of silently rewriting your text.

With `--debug`, overflowing rows are also reported on stderr:

```text
line 3: row 42 chars > limit 20 chars (@)
  line 3 col 2: cell 31 chars, column 4 chars; widening gives 69 chars
  line 1 col 1: cell 4 chars and sets the width
```

The first line names the row, its size and the limit. Each line below it names
one column: the cell size, the column size, and the row size if the column grew.
A line that says "sets the width" names the cell that filled the column.

A bare pipe inside a code span is reported on its own line, because there is no
width problem to describe:

```text
a pipe inside a code span split the cell on line 3; write \| in the code span
```

A row that is both too wide and has such a pipe prints both reports.

## Column width limits

`--column-width` limits a column to N characters. This tool does not wrap cell
text, so a cell that is wider than its column overflows, gets the `@` marker and
makes the exit code 1. The limit never goes below the delimiter floor:
`max(3, --min-dashes)` under style 0, and 1 under the other styles, or N when
you set `--min-dashes N`. The limit applies to header cells too.

```text
$ printf '| Name | Description |\n|---|---|\n| a | a long description |\n' | md-table-formatter --column-width 2=8
@| Name | Description |
| ---  | ---      |
@| a    | a long description |
```

`--column-width 2=12,4=30` sets several columns; `--column-width 20` sets the
limit for every column. Under `--align-all` the limit applies to every table.

## Long cell extraction

`--column-width` can make a cell wider than its column. `--extract-overflow`
keeps the table narrow without losing a word: the cell becomes a marker and the
text moves to a section under the table. `--max-width` does not shorten a table:
a table that is too wide for it is printed as it is, with exit code 1, and no
row gets `@`. Add `--debug` to see the table width and the limit. `--column-width` decides the columns.

```text
$ md-table-formatter --extract-overflow --column-width 2=20 table.md
| Name | Note                 |
| ---  | ---                  |
| a    | a long [5e715ff]     |

### a long [5e715ff]

a long description of the thing
```

The marker is one space, `[`, seven hex characters and `]`: ten columns. The
seven characters are the start of the SHA1 of the cell text, so the marker
points at its own section. A marker is a change to the table text, so a reader
needs the section to know what it means.

The heading repeats the text that is now in the cell and ends with the ref:
`### <short text> [ref]`. It is the cell text, with the same marker at the end.

`--reintegrate` does the reverse: it finds each `### <short text> [ref]`
heading by the ref at the end of the line, puts the text back into the cell
that ends in `[ref]`, and deletes the section.

```text
$ md-table-formatter --reintegrate extracted.md
| Name | Note                            |
| ---  | ---                             |
| a    | a long description of the thing |
```

### Before and after

A long list of fields is wide. Limit the description:

```text
| Field | Type | Description |
| --- | --- | --- |
| id | integer | Stable identifier of the record |
| title | string | Short name shown in the document header |
```

```text
$ md-table-formatter --extract-overflow --column-width 3=24 fields.md
| Field      | Type      | Description              |
| ---        | ---       | ---                      |
| id         | integer   | Stable [950c903]         |
| title      | string    | Short name [cd900c9]     |
| updated_at | timestamp | Time of the [dd3d1ff]    |

### Stable [950c903]

Stable identifier of the record

### Short name [cd900c9]

Short name shown in the document header

### Time of the [dd3d1ff]

Time of the last write, in UTC
```

A plan is wide too. Limit the plan column:

```text
| Day | Plan |
| --- | --- |
| Monday | Train to the coast, walk to the old harbour |
| Tuesday | Museum in the morning, market after lunch |
```

```text
$ md-table-formatter --extract-overflow --column-width 2=26 plan.md
| Day       | Plan                       |
| ---       | ---                        |
| Monday    | Train to the [8e812f1]     |
| Tuesday   | Museum in the [3f8c90b]    |
| Wednesday | Ferry to the [2728924]     |

### Train to the [8e812f1]

Train to the coast, walk to the old harbour

### Museum in the [3f8c90b]

Museum in the morning, market after lunch

### Ferry to the [2728924]

Ferry to the island and back before dark
```

More examples are in `t/golden/extract/`. Each one is a `.in` file, an `.args`
file and an `.out` file, so you can run it by hand:

```bash
perl md-table-formatter --extract-overflow --column-width 2=26 t/golden/extract/extract-travel-plan.in
```

Rules:

- Only body cells are extracted, never header cells.
- The section heading is `### <short text> [ref]`: the text now in the cell,
  then the ref at the end of the line.
- The cut falls after the last `.`, `;`, `:`, `,` that a space follows, else at
  the last space, else at the last column that fits. It never cuts a code span,
  a link target or a `\|`.
- A column narrower than 10 columns cannot hold the marker, so its cells stay
  whole, get `@` and make the exit code 1.
- A column of exactly 10 columns holds the marker alone. The heading is then
  `### [ref]`.
- Two cells with the same text share one section.
- A table that `--max-width` prints unformatted gets no sections.
- A second extraction run adds no section. The column does get narrower,
  because the long text is gone; the text itself is safe in the section.
- `--reintegrate` restores the text as it is and formats the table again. With
a width limit the restored row no longer fits, so it gets `@` and the exit
code is 1. That is expected: the text is back and the table is wide.
- A marker with no section is reported on stderr and left in place.
- A section with no text, or two sections with one ref, stops the run with
exit 1 and no output.

## Delimiter row style

The default delimiter row is spaced, `| --- |`. `--separator compact` fills the
cell with dashes, `|---|`:

```text
$ md-table-formatter --separator compact table.md
| Operation                    | Bg    |
|------------------------------|-------|
| Edit selected element        | douck |
```

`--min-dashes 5` widens the dash run and raises the minimum column width in
every style. A border cell fills its column, so the frame stays closed.

## Vim integration

The docs chapter [Use in Vim](docs/src/vim.md) gives a `<Leader>at` mapping
that formats the table under the cursor and repeats with `.` through the
vim-repeat plugin.

```vim
nnoremap <Leader>at vip:!md-table-formatter --max-row-width 185<CR>
xnoremap <Leader>at :!md-table-formatter --max-row-width 185<CR>
```

## AI Skills integration

There is an example skill, and how to install it, in the `use_as_skill` directory.

## Documentation

The full guide is an mdBook in `docs/`. It has a chapter for every option and
many worked examples. Build or serve it with the make targets:

```bash
make book      # writes docs/book/
make serve     # http://localhost:3000
make open      # build and open in a browser
```

Set `MDBOOK=/path/to/mdbook` or `BOOKPORT=4000` on the command line to change
the binary or the port.

The man page source is `man/md-table-formatter.md`; `make man` renders it.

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

Style 1 (not Markdown):

```text
.--------------------------------------.
| Operation                    | Bg    |
|------------------------------|-------|
| Edit selected element        | douck |
| Add to selection             | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |
'--------------------------------------'
```

Style 4, no top nor bottom:

```text
║ Operation                    ║ Bg    ║
╠══════════════════════════════╬═══════╣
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

Output (default style 0):

```text
# text that is not in a table will be passed back as is

| Operation                    | Bg    |
| ---                          | ---   |
| Edit selected element        | douck |
| Add to selection             | C00-1 |
| Quick link                   | 0A0-1 |
| Duplicate elements           | 0AS-1 |
| Insert flex point (in arrow) | CA0-1 |

| Operation                    | Binding      | extra |
| ---                          | ---          | ---   |
| -----------                  | ---------    |       |
| Edit selected element        | double-click |       |
| Add to selection             | C00-button-1 | a     |
| Quick link                   | 0A0-button-1 |       |
| Duplicate elements           | 0AS-button-1 |       |
| Insert flex point (in arrow) | CA0-button-1 |       |
```

## Aligned tables

With `--align-all`, every table gets the widest column widths of the whole
document, and a table with fewer columns is padded out to the widest table's
column count. `--align-widths` (`-w`) shares the widths but does not add
columns: a two-column table next to a four-column one gets the wider first two
columns and keeps two columns.

```text
# text that is not in a table will be passed back as is

| Operation                    | Bg           |       |
| ---                          | ---          | ---   |
| Edit selected element        | douck        |       |
| Add to selection             | C00-1        |       |
| Quick link                   | 0A0-1        |       |
| Duplicate elements           | 0AS-1        |       |
| Insert flex point (in arrow) | CA0-1        |       |

| Operation                    | Binding      | extra |
| ---                          | ---          | ---   |
| -----------                  | ---------    |       |
| Edit selected element        | double-click |       |
| Add to selection             | C00-button-1 | a     |
| Quick link                   | 0A0-button-1 |       |
| Duplicate elements           | 0AS-button-1 |       |
| Insert flex point (in arrow) | CA0-button-1 |       |
```

## Tests

```bash
make test       # the same as prove -l t
```

The suite is eight files: `t/golden.t` (byte-exact fixtures plus an idempotency
rerun), `t/golden-extract.t` (sixteen extraction examples under
`t/golden/extract/`, each one checked against its `.out` file and round-tripped
through `--reintegrate`), `t/exit.t` (exit codes, the `@` marker and the JSON
diagnostics), `t/align.t` (`--align-all` versus `--align-widths`), `t/gfm.t`,
`t/shorten.t` (the cut rules), `t/extract.t` and `t/reintegrate.t`.

It covers escaped pipes, backslash parity, code-span pipes, alignment
round-trips, CJK and combining-mark widths, tables without a leading pipe,
empty and extra cells, the code-span pipe warning, TSV escaping, column width
limits,
the delimiter styles, multi-table documents under `-a`, `-w`, `-a -w` and
`-w -a` (the later flag wins), the `--max-width` measurement and the exit codes.

`t/gfm.t` re-reads every formatted table with a small GFM parser of its own
and checks that it yields the same cells as the input, so a formatting change
cannot silently alter what the table says. It needs nothing beyond Perl:

```bash
prove -l t/gfm.t
```
