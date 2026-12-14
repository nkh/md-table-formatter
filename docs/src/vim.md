# Use in Vim

Vim can send the lines of a table to `md-table-formatter` and read the result
back into the buffer. Add the `vim-repeat` plugin, and the `.` key formats the
next table at the cursor.

## Install vim-repeat

The plugin `vim-repeat` makes `.` repeat a change that a script registers.
Install it with your plugin manager. For example, with vim-plug:

```vim
Plug 'tpope/vim-repeat'
```

Run `:PlugInstall` and start Vim again. With Vim packages, use
`:packadd vim-repeat`.

## Format the table under the cursor

Add this to your `vimrc`:

```vim
function! FormatMarkdownTable()
    " Remember cursor position
    let l:save_pos = getpos('.')

    " Select paragraph
    execute "normal! vip\<Esc>"

    " Format selected lines
    silent execute "'<,'>!md-table-formatter --max-row-width 180"

    " Restore cursor position
    call setpos('.', l:save_pos)

    " Make repeatable
    call repeat#set("\<Plug>(FormatMarkdownTable)")
endfunction

nnoremap <silent> <Plug>(FormatMarkdownTable) :<C-U>call FormatMarkdownTable()<CR>
nnoremap <silent> <Leader>at <Plug>(FormatMarkdownTable)
```

Put the cursor in a table and press `<Leader>at`. Then move to the next table
and press `.`.

What each part does:

- `vip` selects the paragraph. The table must be one paragraph: keep no blank
  line inside the table.
- `:'<,'>!md-table-formatter --max-row-width 180` sends the selected lines to
  the tool and reads the table back in their place.
- `getpos` and `setpos` put the cursor back.
- `repeat#set()` gives the repeat engine the key sequence
  `\<Plug>(FormatMarkdownTable)`. The `.` key runs that mapping, so it calls
  `FormatMarkdownTable()` at the new cursor line.
- The `<Plug>` mapping must exist. `<Leader>at` maps to it, so the key and `.`
  run the same code.

## Format a visual selection

Add this line for a manual selection:

```vim
xnoremap <Leader>at :!md-table-formatter --max-row-width 180<CR>
```

This mapping does not call `repeat#set()`, so `.` does not repeat it.

## Jump to the next table

This function moves the cursor to the end of the next table:

```vim
function! NextMarkdownTable()
    if search('^\s*|[-:| ]\+|$', 'W')
        normal! j
        while getline('.') =~# '^\s*|'
            if getline(line('.') + 1) !~# '^\s*|'
                break
            endif
            normal! j
        endwhile
    endif
endfunction

nnoremap <Leader>an :call NextMarkdownTable()<CR>
```

## The row limit

`--max-row-width 180` marks a row wider than 180 display columns. The row
keeps its text and gets `@` at the start, and the run exits `1`. Repair the
row, or raise the limit. `--debug` explains the mark in a terminal. See
[Width limits and checks](width.md).
