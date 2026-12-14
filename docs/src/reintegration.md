# Put the text back

`--reintegrate` is the reverse of `--extract-overflow`. It finds each section,
puts the full text back into the cell that carries the ref, deletes the used
section, and formats the table again.

Reintegration reads a ref from the end of a heading. The marker in the cell
also ends with that ref. So a cell and its section are always a pair:

```text
| a    | a long [5e715ff] |
```

```text
### a long [5e715ff]

a long description of the thing
```

The heading text is what the cell says. The ref is the last part of the
heading. The tool reads the ref from there; it does not look for the words
"shortened cell".

## Example 1: round trip

Before: the travel plan after extraction.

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

The table gets its natural width. The sections are gone. No other line of the
document changes.

## Example 2: edit the text first

You can change the body of a section before reintegration. The text that is in
the section at that moment goes into the cell. The ref is not checked against
the new text, so an edit is safe.

Before:

```text
| Day | Plan |
| --- | --- |
| Monday | Train to the [8e812f1] |
| Tuesday | Museum in the [3f8c90b] |

### Train to the [8e812f1]

Train to the coast, then a bus

### Museum in the [3f8c90b]

Museum in the morning, market after lunch
```

Command:

```bash
md-table-formatter --reintegrate plan.md
```

After:

```text
| Day     | Plan                                      |
| ---     | ---                                       |
| Monday  | Train to the coast, then a bus            |
| Tuesday | Museum in the morning, market after lunch |
```

The Monday cell holds the new text. A body may run over more than one line;
the lines are joined with one space. The body ends at the first blank line or
at the next heading.

## Example 3: when it stops

A marker with no section is not fatal. The tool writes a line on standard
error, keeps the marker, formats the table and exits 0:

```text
$ md-table-formatter --reintegrate plan.md
md-table-formatter: no section for [5e715ff]
```

Add the section, or remove the marker by hand.

A section with no body stops the run. Nothing goes to standard output and the
exit code is 1:

```text
$ md-table-formatter --reintegrate plan.md
md-table-formatter: section [5e715ff] has no text
```

Two sections with one ref also stop the run. The tool cannot know which text
is right:

```text
$ md-table-formatter --reintegrate plan.md
md-table-formatter: two sections use [5e715ff]
```

Remove or merge the duplicate heading.

## What counts as a section

A section is a level-3 heading (`###`) whose line ends with `[` and seven
lowercase hex characters and `]`. The text before it is free; it is the short
text that was in the cell.

- A heading without a ref at the end is not a section.
- A heading with a ref that no cell uses is kept in the document.
- A used section is deleted, together with its body and the blank line before
  the heading.
- Two cells with the same text share one section. Both cells get the text, and
  the section is deleted once.

## Which width applies

Reintegration formats the table at its natural width.

- `--column-width` still limits the columns, so a restored cell can get `@`.
- `--max-row-width` still marks a row that does not fit.
- Without either option, the restored table is as wide as its content.

A marked row after reintegration is normal. The text is back and the table is
wide. The exit code is 1. Use `--extract-overflow` again, or edit the cell.
