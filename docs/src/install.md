# Install

## Requirements

- Perl 5.26 or later.
- `git`, only for the clone in the skill installer.
- mdBook, only for the documentation book. The tool does not need it.

The script uses `strict`, `warnings`, `utf8`, `List::Util` and `Digest::SHA`.
All of them ship with Perl. There is nothing to install from CPAN.

## From a checkout

```bash
make test      # run the suite
make check     # syntax-check the program and the man-page converter
make man       # render the man page as text
make book      # build the documentation book into docs/book
make serve     # serve the book on http://localhost:3000
make open      # build the book and open it in a browser
sudo make install
```

`make install` puts the program in `/usr/local/bin` and the man page in
`/usr/local/share/man/man1`. Set `PREFIX` to change both:

```bash
make install PREFIX=$HOME/.local
```

`DESTDIR` stages an install for a package:

```bash
make install DESTDIR=/tmp/stage PREFIX=/usr
```

`make uninstall` removes the program and the man page again. `make clean`
removes `build/` and the built book.

The book targets need `mdbook` on the path. Set `MDBOOK` to use another binary,
and `BOOKPORT` to change the port:

```bash
make book MDBOOK=/opt/mdbook/bin/mdbook
make serve BOOKPORT=4000
```

## From the skill installer

The `use_as_skill` directory holds an installer for the AI skill. It clones the
repository, makes the script executable, links it into `~/.local/bin` and
checks that it runs:

```bash
bash use_as_skill/scripts/install.sh
```

Optional arguments are the clone directory and the bin directory:

```bash
bash use_as_skill/scripts/install.sh ~/.local/share/md-table-formatter ~/.local/bin
```

## Check the install

```bash
md-table-formatter --help
printf '| a | b |\n|---|---|\n| 1 | 2 |\n' | md-table-formatter
```

The second command prints the table with padded columns:

```text
| a   | b   |
| --- | --- |
| 1   | 2   |
```

If the shell says `command not found`, the bin directory is not on `PATH`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

## Bash completion

The tool writes its own completion script. Save the script in the bash
completion directory:

```bash
mkdir -p ~/.local/share/bash-completion/completions
md-table-formatter --completion bash > ~/.local/share/bash-completion/completions/md-table-formatter
```

Open a new shell. Type `md-table-formatter --` and press Tab to see the
options. Some systems read `/etc/bash_completion.d` instead. Save the script
there when that directory exists.

Only bash is supported. Any other shell name gives an error and exit code 2.
