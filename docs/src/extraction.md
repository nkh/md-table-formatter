# Extract long cells

A wide table is hard to read. `--extract-overflow` shortens the cells that do
not fit their column and moves the full text below the table. No word is lost,
and the table stays narrow.

This option changes the text of a cell. Agree with the reader or the author
before you run it. Run it only when the table is too large for its target.

## What a shortened cell looks like

A cell that is wider than its column becomes a short piece of its text and a
marker. The marker is ten columns: one space, `[`, seven lowercase hex
characters and `]`.

Before:

```text
| Name | Note |
| --- | --- |
| a | a long description of the thing |
```

After:

```text
| Name | Note                 |
| ---  | ---                  |
| a    | a long [5e715ff]     |

### a long [5e715ff]

a long description of the thing
```

The seven characters are the start of the SHA1 of the full cell text. The same
text always gets the same marker.

## What the section looks like

The full text goes below the table, once, in a section. The heading repeats the
short text that is now in the cell, and the ref stays at the end of the line:

```text
### a long [5e715ff]

a long description of the thing
```

The heading is the short text plus its marker. A reader can find the cell from
the heading, and the tool can find the heading from the ref at the end.

## How the cut is chosen

The column width is known before the cut. The marker needs 10 columns, so the
budget for the text is the column width minus 10. The cut falls at the last of
these places that fits:

1. after a `.`, `;`, `:` or `,` that a space follows;
2. else at the last space;
3. else at the last column that fits.

The cut never lands inside a code span, inside the target of a link
(`](...)`), or between a backslash and a pipe. Trailing spaces and a dangling
backslash are removed.

## Example 1: shopping list

Before:

```text
| Item | Note |
| --- | --- |
| coffee beans | the dark roast from the corner shop |
| olive oil | one large tin, not the glass bottle |
| bread | ask for the sourdough, sliced |
```

Command:

```bash
md-table-formatter --extract-overflow --column-width 2=22 shopping.md
```

After:

```text
| Item         | Note                   |
| ---          | ---                    |
| coffee beans | the dark [7136318]     |
| olive oil    | one large [b8f3364]    |
| bread        | ask for the [cb0cbb4]  |

### the dark [7136318]

the dark roast from the corner shop

### one large [b8f3364]

one large tin, not the glass bottle

### ask for the [cb0cbb4]

ask for the sourdough, sliced
```

The column is 22 wide, so each cell holds 12 columns of text and the 10-column
marker. The words stay in the same order.

## Example 2: API fields

Before:

```text
| Field | Type | Description |
| --- | --- | --- |
| id | integer | Stable identifier of the record |
| title | string | Short name shown in the document header |
| updated_at | timestamp | Time of the last write, in UTC |
```

Command:

```bash
md-table-formatter --extract-overflow --column-width 3=24 api.md
```

After:

```text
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

Only column 3 has a width limit. The other columns keep their natural width,
so the short cells `id`, `integer` and `timestamp` are not touched.

## Example 3: travel plan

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

[Put the text back](reintegration.md) shows the same file after
`--reintegrate`. The table gets its natural width again.

## Rules and limits

- Only body cells are extracted. A header cell that is too wide gets `@` and
  the exit code is 1.
- A column narrower than 10 columns cannot hold the marker. Its cells stay
  whole, the row gets `@` and the exit code is 1.
- A column of exactly 10 columns holds the marker alone. The heading is then
  `### [ref]`.
- Two cells with the same text share one section.
- A second run adds no section for a marker that already has one.
- A table that `--max-width` prints unformatted gets no section.
- `--extract-overflow` and `--reintegrate` are exclusive. Use of both exits 2.
- `--column-width` alone does not extract. It only marks the wide cell with
  `@` and exits 1. Add `--extract-overflow` to move the text out.

## A column that is too narrow

Before:

```text
| Name | Note |
|---|---|
| a | a long description of the thing |
```

Command:

```bash
md-table-formatter --extract-overflow --column-width 2=8
```

After:

```text
| Name | Note     |
| ---  | ---      |
@| a    | a long description of the thing |
```

The column has 8 columns and the marker needs 10. The text stays, the row is
marked, and the exit code is 1. Use a width of at least 10.

## Choosing the column width

`--column-width C=N` sets the width of column C. The width N holds the short
text and the 10-column marker. A row also adds a pipe, a space on each side of
the text, and the space before the marker.

Pick N from the space you have:

- For a terminal of 80 columns, use about 40.
- For a README that readers see at 100 columns, use about 60.
- For a narrow side panel, use 24 and read the full text in the sections
  below the table.

Run the tool with `--debug` first. The report names the cell that is too
wide, with its column. That tells you which column to limit, and by how much.
