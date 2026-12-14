# Introduction

`md-table-formatter` is one Perl script. It reads Markdown pipe tables, aligns
the columns and writes the result to standard output. Text around the tables
comes out unchanged. You can run it on a whole document that mixes prose and
several tables.

The tool does four jobs:

1. **Align** the columns, so every row has the same width.
2. **Check** the width, so a table that is too wide does not reach a reader.
3. **Extract** the text of a long cell, so a wide table stays narrow and no
   text is lost.
4. **Put the text back**, when you need the full cell again.

The script needs only Perl 5.26 and modules that ship with Perl. You can copy
the one file to another machine and run it there.

## What the tool does not do

- It does not author tables for you.
- It does not wrap cell text. A cell is one line, as GFM requires.
- It does not change the words of a cell. Extraction cuts a cell, but the full
  text stays in the same file, below the table.

## Where to start

Read [Install](install.md), then [Quick start](quick-start.md). If a table is
too wide, read [Extract long cells](extraction.md).
