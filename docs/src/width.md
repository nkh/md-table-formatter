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

## `--check-width`

`--check-width` adds one JSON object per marked row on standard error. Use it
in a script or in CI:

```bash
md-table-formatter -r 20 -c table.md > /dev/null
```

Before:

```text
| Name | Note |
|---|---|
| a | a long description of the thing |
```

Standard error:

```json
{"line": 3, "column_widths": [4, 4], "cells_widths": [1, 31], "cells_rendered_widths": [1, 31]}
```

Exit code `0` means every row fits. Exit code `1` means at least one row is
marked.

| Field | Meaning |
| --- | --- |
| `line` | the input line number of the row |
| `column_widths` | the width the formatter gave each column |
| `cells_widths` | the display width of each cell as written |
| `cells_rendered_widths` | the width each cell renders at |

The rendered width drops escapes, `<br>`, backticks and emphasis markers. It
shows what a reader sees.

A pipe inside a code span has no width problem, so it gets its own object:

```json
{"line": 3, "pipe_in_code_span": true}
```

A row can produce both objects. Repair the code span, and the object goes away.

## `--column-width`

`--column-width` caps a column below its natural width. The cell is not
wrapped, so a cell wider than the cap overflows, gets `@` and sets exit 1.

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

A cap only narrows a column. It never widens one. The cap never goes below the
delimiter floor. Under style 0 the floor is `max(3, --min-dashes)`. The other
styles size a column to its content, so their floor is 1. When you set
`--min-dashes N`, every style keeps a column at least N wide.

Three forms:

```bash
md-table-formatter --column-width 20        # every column
md-table-formatter --column-width 2=12      # column 2 only
md-table-formatter --column-width 2=12,4=30 # several columns
```

Repeat the option to set more columns. A later value for the same column wins.

An example where the cap is larger than the content. Nothing changes:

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

The column is 18 wide, and the cap is 20, so the cap does not apply.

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

## Which limit should I use?

- In a script or CI gate: `--max-row-width 185 --check-width`.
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
