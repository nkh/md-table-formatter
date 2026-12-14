# Cross-table alignment

`--align-all` (`-a`) shares the column widths across every table in the
document. It also pads a short table out to the widest table's column count,
so the pipes of the tables line up in the source.

`--align-widths` (`-w`) shares the widths but does not add columns. A table
keeps its own column count.

If you give both flags, the one that comes later wins.

## Input

The examples in this chapter read this file, `tables.md`:

```text
| Operation | Bg |
| --- | --- |
| Edit | double-click |
| Add | C00-1 |

| Operation | Binding | extra |
| --- | --- | --- |
| Edit | double-click | a |
| Add | C00-button-1 | b |
```

Without a flag, the formatter aligns each table on its own. The first table
is narrow, so its second column does not line up with the second column of the
wide table.

## Example 1: `--align-all`

```bash
md-table-formatter -a tables.md
```

Before: see the input above.

After:

```text
| Operation | Bg           |       |
| ---       | ---          | ---   |
| Edit      | double-click |       |
| Add       | C00-1        |       |

| Operation | Binding      | extra |
| ---       | ---          | ---   |
| Edit      | double-click | a     |
| Add       | C00-button-1 | b     |
```

The first table gains a third, empty column. Column 2 of both tables has the
width of `double-click`, the widest cell in that position.

A table with a column that is missing gets an empty header cell. The delimiter
row gets `---` for that column.

## Example 2: `--align-widths`

```bash
md-table-formatter -w tables.md
```

After:

```text
| Operation | Bg           |
| ---       | ---          |
| Edit      | double-click |
| Add       | C00-1        |

| Operation | Binding      | extra |
| ---       | ---          | ---   |
| Edit      | double-click | a     |
| Add       | C00-button-1 | b     |
```

The first table keeps two columns. Its second column takes the width of column
2 of the wide table, because both are column 2.

Use `-w` when the tables say different things but a reader compares their
first columns.

## Example 3: a header wider than a cell

A header is part of the column width. A column is never narrower than its
header, even when every body cell is short.

Before:

```text
| A very long header | B |
| --- | --- |
| a | b |
```

Command:

```bash
md-table-formatter table.md
```

After:

```text
| A very long header | B   |
| ---                | --- |
| a                  | b   |
```

The header cell sets the width here. The same rule applies under `-a` and
`-w`: the shared width is the widest header or cell in that column position.

## Example 4: a width limit under `--align-all`

`--column-width` applies after the shared widths are known. The limit narrows
that column in every table. A cell wider than the limit overflows, gets `@` and
sets exit code 1. The tool does not wrap it.

Before: the same two tables.

```bash
md-table-formatter -a --column-width 2=10 tables.md
```

After:

```text
| Operation | Bg         |       |
| ---       | ---        | ---   |
@| Edit      | double-click |       |
| Add       | C00-1      |       |

| Operation | Binding    | extra |
| ---       | ---        | ---   |
@| Edit      | double-click | a     |
@| Add       | C00-button-1 | b     |
```

The column is 10 wide, so `double-click` (12 columns) and `C00-button-1`
(12 columns) do not fit. The marked rows exit 1. Add `--extract-overflow` if
you want the long cells moved below the table instead.

## When to use it

- Use `-a` when a document has several tables that a reader compares row by
  row, and the column count is the same.
- Use `-w` when the tables differ in shape but the first columns should match.
- Use neither flag for the narrowest possible table. This is the default, and
  it is the best choice for text that wraps.
