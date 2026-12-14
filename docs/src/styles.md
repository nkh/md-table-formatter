# Styles and borders

`--style N` (or `-s N`) selects the look of the table. The default is `0`,
pure Markdown.

| N | Name | Valid Markdown | Use |
| --- | --- | --- | --- |
| 0 | Markdown | yes | `.md` files, GFM output |
| 1 | Asciio | no | terminal display |
| 2 | ASCII | no | terminal display |
| 3 | Light box drawing | no | terminal display |
| 4 | Heavy box drawing | no | terminal display |
| 5 | Spaces only | no | plain text notes |
| 6 | Horizontal lines | no | plain text notes |

Styles 1 to 6 are not valid Markdown. Use style 0 for every file that you
keep. A style only changes the border characters and the delimiter row. It
never changes the content of a cell.

## Input

Every example below reads this file, `table.md`:

```text
| Operation | Key |
| --- | --- |
| Save | Ctrl-S |
| Quit | Ctrl-Q |
```

The input has no padding. The formatter adds it.

## Example 1: style 0, Markdown

```bash
md-table-formatter table.md
```

Before:

```text
| Operation | Key |
| --- | --- |
| Save | Ctrl-S |
| Quit | Ctrl-Q |
```

After:

```text
| Operation | Key    |
| ---       | ---    |
| Save      | Ctrl-S |
| Quit      | Ctrl-Q |
```

Style 0 never prints a top or a bottom border line, because a GFM table has
none. The delimiter row is `| --- |`. A viewer draws the header rule.

## Example 2: style 1, Asciio

```bash
md-table-formatter -s 1 table.md
```

After:

```text
.--------------------.
| Operation | Key    |
|-----------|--------|
| Save      | Ctrl-S |
| Quit      | Ctrl-Q |
'--------------------'
```

Style 1 closes the frame with `.` and `'` corners. A border cell is filled
with `-`, so the corners meet the lines.

## Example 3: style 2, ASCII

```bash
md-table-formatter -s 2 table.md
```

After:

```text
+-----------+--------+
| Operation | Key    |
+-----------+--------+
| Save      | Ctrl-S |
| Quit      | Ctrl-Q |
+-----------+--------+
```

Style 2 uses only `+`, `-` and `|`. It is safe in any terminal and any font.

## Example 4: style 3, light box drawing

```bash
md-table-formatter -s 3 table.md
```

After:

```text
┌───────────┬────────┐
│ Operation │ Key    │
├───────────┼────────┤
│ Save      │ Ctrl-S │
│ Quit      │ Ctrl-Q │
└───────────┴────────┘
```

Style 3 needs a font with the light box-drawing characters.

## Example 5: style 4, heavy box drawing

```bash
md-table-formatter -s 4 table.md
```

After:

```text
╔═══════════╦════════╗
║ Operation ║ Key    ║
╠═══════════╬════════╣
║ Save      ║ Ctrl-S ║
║ Quit      ║ Ctrl-Q ║
╚═══════════╩════════╝
```

Style 4 is the heavy form of style 3.

## Example 6: style 5, spaces only

```bash
md-table-formatter -s 5 table.md
```

After:

```text
                      
  Operation   Key     
                      
  Save        Ctrl-S  
  Quit        Ctrl-Q  
                      
```

Style 5 has no border characters at all. The blank lines keep the row height.

## Example 7: style 6, horizontal lines

```bash
md-table-formatter -s 6 table.md
```

After:

```text
 ___________ ________ 
  Operation   Key     
 ___________ ________ 
  Save        Ctrl-S  
  Quit        Ctrl-Q  
 ___________ ________ 
```

Style 6 draws a line of `_` under each column. The line fills the cell, so it
has the same width as the cell above it. `--min-dashes N` makes each column at
least N wide, and the line grows with it.

## Borders

`--no-top` drops the top line, `--no-bottom` the bottom line, and `--no-sides`
the side characters. The options work with every style.

### Example 8: no sides in style 0

```bash
md-table-formatter --no-sides table.md
```

After:

```text
Operation | Key   
---       | ---   
Save      | Ctrl-S
Quit      | Ctrl-Q
```

The output is still a valid GFM table. A leading and a trailing pipe are
optional.

### Example 9: no top and no bottom in style 2

```bash
md-table-formatter -s 2 --no-top --no-bottom table.md
```

After:

```text
| Operation | Key    |
+-----------+--------+
| Save      | Ctrl-S |
| Quit      | Ctrl-Q |
```

With no top line, the first line is the header. With no bottom line, the last
line is the last row.

## Delimiter row

`--separator spaced` is the default: `| --- |`. `--separator compact` fills
each delimiter cell with dashes: `|---|`.

### Example 10: compact delimiter row

```bash
md-table-formatter --separator compact table.md
```

Before:

```text
| Operation | Key |
| --- | --- |
| Save | Ctrl-S |
| Quit | Ctrl-Q |
```

After:

```text
| Operation | Key    |
|-----------|--------|
| Save      | Ctrl-S |
| Quit      | Ctrl-Q |
```

The dash run has the width of the column, so the delimiter row lines up with
the rows above and below it.

### Example 11: more dashes in style 0

`--min-dashes N` sets the smallest dash run in a delimiter cell. It also sets
the smallest column width, so a value above 3 makes a short column wider.
This option applies to style 0 only.

```bash
md-table-formatter --separator compact --min-dashes 6
```

Before:

```text
| a | b |
|---|---|
| x | y |
```

After:

```text
| a      | b      |
|--------|--------|
| x      | y      |
```

Each column is now six columns wide. With the default `--min-dashes 3`, the
same table keeps `| a | b |` and a three-dash delimiter row.

### Example 12: `--min-dashes` with another style

Styles 1 to 6 use `--min-dashes` as a minimum column width. The border fills
each cell, so the frame stays closed with no gap and no stray space.

```bash
md-table-formatter -s 2 --min-dashes 6
```

Before:

```text
| a | b |
|---|---|
| x | y |
```

After:

```text
+--------+--------+
| a      | b      |
+--------+--------+
| x      | y      |
+--------+--------+
```

Each column is 6 columns wide, because that is the value you asked for. The
frame stays closed. Without `--min-dashes` the columns would be as narrow as
the content:

```text
+---+---+
| a | b |
+---+---+
| x | y |
+---+---+
```

## Which style to use

- Save files with style 0.
- Read a table in a plain terminal with style 2.
- Read a table with rich borders in style 3 or 4.
- Paste a table into plain text with style 5 or 6.
