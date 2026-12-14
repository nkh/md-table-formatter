# Quick start

The tool reads a file, or standard input, and writes to standard output. It
never edits a file in place.

## Example 1: align a table

Before:

```text
| Name | Note |
|---|---|
| coffee beans | dark roast |
| oil | one tin |
```

Command:

```bash
md-table-formatter table.md
```

After:

```text
| Name         | Note       |
| ---          | ---        |
| coffee beans | dark roast |
| oil          | one tin    |
```

The delimiter row becomes `| --- |`. The columns grow to the widest cell.

## Example 2: format a file without losing it

The shell empties a file before the command runs, so never redirect onto the
same file. Go through a temporary file:

```bash
md-table-formatter -r 185 doc.md > doc.md.tmp && mv doc.md.tmp doc.md
```

`-r 185` is `--max-row-width 185`. It marks a row that is wider than 185
display columns.

## Example 3: check without writing

Before:

```text
| Name | Note |
|---|---|
| a | a long description of the thing |
```

Command:

```bash
md-table-formatter -r 20 --debug table.md > /dev/null
```

Standard error:

```text
line 3: row 42 chars > limit 20 chars (@)
  line 3 col 2: cell 31 chars, column 4 chars; widening gives 69 chars
  line 1 col 1: cell 4 chars and sets the width
```

Exit code `0` means every row fits. Exit code `1` means at least one row is too
wide. Add `--debug` to see these words on standard error.

## Example 4: shorten a wide table

Before:

```text
| Day | Plan |
| --- | --- |
| Monday | Train to the coast, walk to the old harbour |
| Tuesday | Museum in the morning, market after lunch |
| Wednesday | Ferry to the island and back before dark |
```

Command:

```bash
md-table-formatter --extract-overflow --column-width 2=26 plan.md
```

After:

```text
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

The table stays narrow, and the full text stays in the file.

## Example 5: put the text back

Before: the table above, after the extraction.

Command:

```bash
md-table-formatter --reintegrate plan.md
```

After:

```text
| Day       | Plan                                        |
| ---       | ---                                         |
| Monday    | Train to the coast, walk to the old harbour |
| Tuesday   | Museum in the morning, market after lunch   |
| Wednesday | Ferry to the island and back before dark    |
```

This puts each full text into its cell, deletes the sections and formats the
table at its natural width.

## Example 6: draw ASCII borders

Before:

```text
| Key | Value |
| --- | --- |
| a | 1 |
| b | 2 |
```

Command:

```bash
md-table-formatter -s 2 -r 100 table.md
```

After:

```text
+-----+-------+
| Key | Value |
+-----+-------+
| a   | 1     |
| b   | 2     |
+-----+-------+
```

Style 2 is easy to read in a plain terminal. Style 0 is the only style that is
valid Markdown.

## Example 7: convert a spreadsheet export

Before, `data.tsv`:

```text
name	role
Ada	engineer
```

Command:

```bash
md-table-formatter --from-TSV data.tsv > data.md
```

After:

```text
| name | role     |
| ---  | ---      |
| Ada  | engineer |
```

The first line becomes the header. Add `--TSV-no-header` when the file has no
header line.

## Next steps

- [Tables and cells](tables.md) for the input rules.
- [Width limits and checks](width.md) for the limits and the `@` marker.
- [Extract long cells](extraction.md) for wide tables.
