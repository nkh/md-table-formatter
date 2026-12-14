# TSV input

`--from-TSV` converts tab-separated text to a Markdown table. The first line is
the header. A delimiter row is added below it.

## Example 1: plain TSV

Before, `data.tsv`:

```text
name	role
Ada	engineer
```

Command:

```bash
md-table-formatter --from-TSV data.tsv
```

After:

```text
| name | role     |
| ---  | ---      |
| Ada  | engineer |
```

## Example 2: no header line

Before, `data.tsv`:

```text
Ada	engineer
Bob	artist
```

Command:

```bash
md-table-formatter --from-TSV --TSV-no-header data.tsv
```

After:

```text
| Ada | engineer |
| --- | -------- |
| Bob | artist   |
```

With `--TSV-no-header`, the first line is data. The formatter still prints the
first row as the header of the Markdown table, because GFM needs a header row.

## Example 3: a quoted field

A field may be quoted with double quotes. A doubled quote inside a quoted field
is one quote. The quotes are removed.

Before:

```text
name	note
Ada	"one, two"
Bob	say "hi"
```

Command:

```bash
md-table-formatter --from-TSV data.tsv
```

After:

```text
| name | note     |
| ---  | ---      |
| Ada  | one, two |
| Bob  | say "hi" |
```

## Example 4: a tab inside a field

A table cell cannot hold a tab. A tab inside a quoted field becomes one space.

Before:

```text
name	note
Ada	"one	two"
```

After:

```text
| name | note    |
| ---  | ---     |
| Ada  | one two |
```

## Example 5: backslashes and pipes in the data

Backslashes are doubled and pipes get a backslash. The new table parses again
without changing the data.

Before:

```text
pattern
a|b
```

After:

```text
| pattern |
| ---     |
| a\|b    |
```

Run the formatter once more on the result. The table does not change.

## Example 6: a trailing tab

A trailing tab makes an empty last field. The table gets an empty last column,
which is padded to the minimum width.

Before:

```text
a	b	
1	2	
```

After:

```text
| a   | b   |     |
| --- | --- | --- |
| 1   | 2   |     |
```

## Conversion and other options

The conversion happens first. Every other option then works on the new tables:

```bash
md-table-formatter --from-TSV -a data.tsv
md-table-formatter --from-TSV --separator compact data.tsv
```

A blank line in a TSV file becomes a table row. Remove a trailing blank line
before the conversion when you want a clean table.
