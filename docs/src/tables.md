# Tables and cells

## What starts a table

A table starts in one of two ways:

- a line with a leading pipe, or
- a header line without a leading pipe, followed by a delimiter row.

Leading and trailing pipes are optional. A row may have fewer cells than the
header; the formatter pads it. A row may have more cells; the table grows the
extra columns.

## Example 1: with leading pipes

Before:

```text
| Name | Note |
|---|---|
| a | b |
```

Command:

```bash
md-table-formatter table.md
```

After:

```text
| Name | Note |
| ---  | ---  |
| a    | b    |
```

## Example 2: without leading pipes

Before:

```text
Name | Note
--- | ---
a | b
```

After:

```text
| Name | Note |
| ---  | ---  |
| a    | b    |
```

Both forms give the same table. The formatter writes the leading and trailing
pipes, because GFM readers accept them everywhere.

## Example 3: a table among prose

Before:

```text
# Notes

The table below is the only table in this file.

| Key | Value |
| --- | --- |
| a | 1 |

Text after the table is not touched.
```

After:

```text
# Notes

The table below is the only table in this file.

| Key | Value |
| --- | ---   |
| a   | 1     |

Text after the table is not touched.
```

Every non-table line comes out as it went in. The formatter aligns each table
on its own.

## Delimiter row

The delimiter row sets the alignment. The formatter reads three forms and
writes them back.

| Marker | Meaning |
| --- | --- |
| `---` | no alignment |
| `:---` | left |
| `:---:` | centre |
| `---:` | right |

## Example 4: alignment markers

Before:

```text
| Left | Centre | Right |
| :--- | :---: | ---: |
| a | b | c |
```

After:

```text
| Left | Centre | Right |
| :--- | :---:  | ---:  |
| a    |   b    |     c |
```

The markers stay in the delimiter row. The body cells are padded to the
alignment: `b` moves right, `c` moves to the right edge.

## Example 5: a missing delimiter row

Before:

```text
| Name | Note |
| coffee beans | dark roast |
```

After:

```text
| Name         | Note       |
| ---          | ---        |
| coffee beans | dark roast |
```

A table that starts with a pipe does not need a delimiter row. The formatter
adds one, with no alignment markers.

## Escaped pipes

Only the backslash is special. A pipe is a cell boundary unless an odd number
of backslashes comes before it.

## Example 6: one cell with a pipe

Before:

```text
| Note |
|---|
| left \| right |
```

After:

```text
| Note          |
| ---           |
| left \| right |
```

The pipe stays inside the cell, and the backslash stays in the source.

## Example 7: a pipe inside a code span

Before:

```text
| Code | Meaning |
| --- | --- |
| `a|b` | a pipe |
```

After:

```text
| Code | Meaning |        |
| ---  | ---     | ---    |
@| `a   | b`      | a pipe |
```

GFM splits the row into cells before it parses the code span. This row has
three cells, not two. The formatter prints the row with `@` and exits `1`.

Write the pipe as `\|` when you want it inside the cell:

Before:

```text
| Code | Meaning |
| --- | --- |
| `a\|b` | a pipe |
```

After:

```text
| Code   | Meaning |
| ---    | ---     |
| `a\|b` | a pipe  |
```

The row is not marked, and the exit code is 0.

## Example 8: East Asian text

Before:

```text
| 名前 | Note |
|---|---|
| 日本語のテキスト | x |
```

After:

```text
| 名前             | Note |
| ---              | ---  |
| 日本語のテキスト | x    |
```

A wide character counts as two display columns. A combining mark counts as
zero. An escaped pipe counts as two source columns, backslash and pipe.

## Example 9: empty and extra cells

Before:

```text
| a | b | c |
|---|---|---|
| 1 | 2 |
| 3 | 4 | 5 | 6 |
```

After:

```text
| a   | b   | c   |     |
| --- | --- | --- | --- |
| 1   | 2   |     |     |
| 3   | 4   | 5   | 6   |
```

The short row is padded. The extra cell grows the table to four columns. An
empty column gets a minimum width of 3, so the delimiter row stays renderable.

## Example 10: escaped backslash before a pipe

Before:

```text
| A | B |
|---|---|
| x \\| y |
```

After:

```text
| A    | B   |
| ---  | --- |
| x \\ | y   |
```

The two backslashes are literal, so the row has two cells: `x \\` and `y`. The
formatter does not guess what the author meant. Write `\\\|` when you want a
literal backslash and then a literal pipe in one cell.
