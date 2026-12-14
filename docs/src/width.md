# Width limits and checks

The formatter knows three width limits. Each one does a different job.

| Option | Limit | What happens |
| --- | --- | --- |
| `--max-width N` | the whole table | the table is printed as it was read, exit 1 |
| `--max-row-width N` | one row | the row gets `@`, exit 1 |
| `--column-width N`, `C=N` | one column or every column | the cell overflows, gets `@`, exit 1 |

`--max-width` and `--max-row-width` default to 10000. That value is high enough
to mean "no limit".

## `--max-row-width`

The tool measures a row after it formats the row. A row that does not fit is
written with `@` before the first pipe, and the exit code is 1.

Before:

```text
| Name | Note |
|---|---|
| a | a long description of the thing |
```

Command:

```bash
md-table-formatter --max-row-width 20 table.md
```

After:

```text
| Name | Note |
| ---  | ---  |
@| a    | a long description of the thing |
```

The wide row does not make the columns wider, because it is already over the
limit. The header row stays within 20 columns, so it is not marked.

`@` is a marker, not table syntax. While the marker is there, the output is
not a valid table row. Fix the content and run the formatter again.

## Why a short row can be marked

A row marks a column wider only while the whole row still fits the limit. A
long row can fill a column, and then leave no room for another row to widen a
different column. The marker goes on the row that does not fit, not on the row
that used the space.

Before:

```text
| Key | Note |
|---|---|
| h | A long note that needs the second column to be wide. |
| PgDn | Page |
```

Command:

```bash
md-table-formatter --max-row-width 62 table.md
```

After:

```text
| Key | Note                                                 |
| --- | ---                                                  |
| h   | A long note that needs the second column to be wide. |
@| PgDn | Page                                                 |
```

The line `PgDn` looks short. Its first cell has 4 characters, but the column
is 3 characters wide. The second column is 52 characters wide because of line
3. If the first column grew to 4 characters, the row would be 64 characters
wide. The limit is 62. So the first column stays narrow, and line 4 gets `@`.

## `--debug`

`--debug` explains each marked row on standard error, in plain words:

```bash
md-table-formatter --max-row-width 62 --debug table.md > /dev/null
```

```text
line 4: row 63 chars > limit 62 chars (@)
  line 4 col 1: cell 4 chars, column 3 chars; widening gives 64 chars
  line 3 col 2: cell 52 chars and sets the width
```

Every message gives the line and the column. Every number carries the unit
`chars`. A wide CJK character counts as two. The tool cannot know which text
you want to shorten. That is your choice.

When `--column-width` is the cause, the message names the option:

```bash
md-table-formatter --column-width 2=8 --debug table.md > /dev/null
```

```text
line 3: cell wider than its column (@)
  line 3 col 2: cell 18 chars, column 8 chars (--column-width)
```

The first line names the row, its size and the limit. Each line below it names
one column: the cell size, the column size, and the row size if the column grew.
A line that says "sets the width" names the cell that filled the column.

A pipe inside a code span has no width problem, so it gets its own line:

```text
a pipe inside a code span split the cell on line 3; write \| in the code span
```

A row can print both messages. Repair the code span, and its line goes away.

`--debug --json` replaces the words with a JSON object.

## `--json`

`--json` alone prints nothing. Add `--debug` and each report becomes a pretty
JSON object in place of the words. Every width is a char count.

```bash
md-table-formatter -r 20 --debug --json table.md > /dev/null
```

Standard error:

```json
{
  "line": 3,
  "cause": "max-row-width",
  "message": "line 3: row 42 chars > limit 20 chars (@)",
  "row_width": 42,
  "row_limit": 20,
  "columns": [
    {
      "index": 1,
      "text": "a",
      "cell_width": 1,
      "column_width": 4,
      "width_set_by": {
        "line": 1,
        "text": "Name",
        "cell_width": 4
      }
    },
    {
      "index": 2,
      "text": "a long description of the thing",
      "cell_width": 31,
      "column_width": 4,
      "row_width_if_widened": 69
    }
  ]
}
```

Each object has a `line`, a `cause` and a `message`. The `message` repeats the
words that `--debug` prints. `columns` lists the cells of the row.

| Field | Meaning |
| --- | --- |
| `line` | the input line of the row, or of the table |
| `cause` | `max-row-width`, `column-width`, `max-width` or `pipe-in-code-span` |
| `message` | the report as one sentence |
| `row_width`, `row_limit` | the row size and the limit that marked it |
| `table_width`, `table_limit` | the table size and the limit that stopped formatting |
| `columns` | one object per cell of the row |
| `index` | the column number, from 1 |
| `text` | the cell text as written |
| `cell_width`, `column_width` | the cell size and the column size |
| `row_width_if_widened` | the row size if this column grew to fit the cell |
| `width_set_by` | the line and the cell that set this column width |
| `limited_by` | the option that set this column width |

`--json` needs `--debug`. It changes no output and no exit status.

## `--column-width`

`--column-width` limits a column to a width below its natural width. The cell
is not wrapped, so a cell wider than the limit overflows, gets `@` and sets
exit 1.

Before:

```text
| Name | Description |
|---|---|
| a | a long description |
```

Command:

```bash
md-table-formatter --column-width 2=8 table.md
```

After:

```text
@| Name | Description |
| ---  | ---        |
@| a    | a long description |
```

Both rows are marked: the header `Description` is also wider than 8 columns.

`--column-width` only makes a column narrower. It never makes one wider. The
limit never goes below the delimiter floor. Under style 0 the floor is `max(3, --min-dashes)`. The other
styles size a column to its content, so their floor is 1. When you set
`--min-dashes N`, every style keeps a column at least N wide.

Three forms:

```bash
md-table-formatter --column-width 20        # every column
md-table-formatter --column-width 2=12      # column 2 only
md-table-formatter --column-width 2=12,4=30 # several columns
```

Repeat the option to set more columns. A later value for the same column wins.

An example where the limit is larger than the content. Nothing changes:

Before and after:

```text
| Name | Description        |
| ---  | ---                |
| a    | a long description |
```

Command:

```bash
md-table-formatter --column-width 2=20 table.md
```

The column is 18 wide and the limit is 20, so the limit does not apply.

## `--max-width`

`--max-width` limits the whole table. A table that would be wider is printed
exactly as it was read, and the exit code is 1.

Before:

```text
| Name | Description |
|---|---|
| a | a long description |
```

Command:

```bash
md-table-formatter --max-width 20 table.md
```

After:

```text
| Name | Description |
|---|---|
| a | a long description |
```

The tool does not wrap a cell and it does not shorten a table for this limit.
Use `--column-width` with `--extract-overflow` when you want a shorter table.

No row gets `@` here, because the tool does not touch the table. Exit code 1 is
the only sign. Add `--debug` to see the table width and the limit:

```text
$ md-table-formatter --max-width 20 --debug table.md
line 1: table 29 chars > limit 20 chars; unchanged
```

## Which limit should I use?

- In a script or CI gate: `--max-row-width 185 --debug`.
- For a quick look in a terminal: `--max-width` set to the terminal width.
- To make a wide table readable: `--extract-overflow --column-width 2=24`.

## Example: row width with a wide character

Before:

```text
| Term | Meaning |
|---|---|
| 日本語 | Japanese |
```

`日本語` is three characters but six display columns. The formatter counts the
six, because that is the space the text takes on the screen.

## Example: no limit

Without a width option, the formatter aligns the table and never marks a row.
A 300-column table goes out without a warning. Pass a limit when the width
matters.
