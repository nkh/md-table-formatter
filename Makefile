# Makefile for md-table-formatter
#
# Targets are self-documenting: a line "name: ## description" is picked up by
# `make help`. Override the install locations on the command line, e.g.
#
#   make install PREFIX=$HOME/.local
#   make install DESTDIR=/tmp/stage PREFIX=/usr

PREFIX  ?= /usr/local
BINDIR  ?= $(PREFIX)/bin
MANDIR  ?= $(PREFIX)/share/man/man1
INSTALL ?= install

PROG          = md-table-formatter
MDBOOK        ?= mdbook
BOOKDIR        = docs
BOOKPORT      ?= 3000
BOOKINDEX      = $(BOOKDIR)/book/index.html
MANSRC        = man/md-table-formatter.md
MANCONV       = man/md2man.pl
BUILDDIR      = build
MAN1          = $(BUILDDIR)/md-table-formatter.1
INSTALLED_MAN = $(DESTDIR)$(MANDIR)/md-table-formatter.1

.PHONY: help test check man book serve open install uninstall clean

help: ## show this help
	@echo 'Usage: make [target] [VARIABLE=value]'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN { FS = ":.*## " } /^[a-zA-Z0-9_-]+:.*## / { printf "  %-12s %s\n", $$1, $$2 }' Makefile
	@echo ''
	@echo 'Variables (current values):'
	@echo '  PREFIX=$(PREFIX)'
	@echo '  BINDIR=$(BINDIR)'
	@echo '  MANDIR=$(MANDIR)'
	@echo '  DESTDIR=$(DESTDIR)'
	@echo '  INSTALL=$(INSTALL)'
	@echo '  MDBOOK=$(MDBOOK)'
	@echo '  BOOKPORT=$(BOOKPORT)'

test: ## run the test suite
	prove -l t

check: ## syntax-check the program and the man-page converter
	perl -c $(PROG)
	perl -c $(MANCONV)

$(MAN1): $(MANSRC) $(MANCONV)
	@mkdir -p $(BUILDDIR)
	perl $(MANCONV) < $(MANSRC) > $(MAN1)

man: $(MAN1) ## render the generated man page as plain text
	@if command -v groff >/dev/null 2>&1; then \
		groff -man -Tutf8 $(MAN1); \
	else \
		echo "generated $(MAN1); install groff to render it"; \
	fi

book: ## build the mdBook documentation into docs/book
	@command -v $(MDBOOK) >/dev/null 2>&1 || { echo 'make book: $(MDBOOK) not found; install mdBook' >&2; exit 1; }
	$(MDBOOK) build $(BOOKDIR)

serve: ## serve the docs with a local web server and reload on change
	@command -v $(MDBOOK) >/dev/null 2>&1 || { echo 'make serve: $(MDBOOK) not found; install mdBook' >&2; exit 1; }
	$(MDBOOK) serve $(BOOKDIR) --port $(BOOKPORT)

open: book ## build the docs and open them in a browser
	@if command -v xdg-open >/dev/null 2>&1; then \
		xdg-open "$(BOOKINDEX)"; \
	elif command -v open >/dev/null 2>&1; then \
		open "$(BOOKINDEX)"; \
	else \
		echo "built $(BOOKINDEX); open it in a browser"; \
	fi

install: $(MAN1) ## install the program and the man page
	@test -f $(PROG) || { echo 'make install: $(PROG) not found' >&2; exit 1; }
	@if command -v $(INSTALL) >/dev/null 2>&1; then \
		$(INSTALL) -d "$(DESTDIR)$(BINDIR)" "$(DESTDIR)$(MANDIR)" && \
		$(INSTALL) -m 755 $(PROG) "$(DESTDIR)$(BINDIR)/$(PROG)" && \
		$(INSTALL) -m 644 $(MAN1) "$(INSTALLED_MAN)"; \
	else \
		mkdir -p "$(DESTDIR)$(BINDIR)" "$(DESTDIR)$(MANDIR)" && \
		cp $(PROG) "$(DESTDIR)$(BINDIR)/$(PROG)" && \
		chmod 755 "$(DESTDIR)$(BINDIR)/$(PROG)" && \
		cp $(MAN1) "$(INSTALLED_MAN)" && \
		chmod 644 "$(INSTALLED_MAN)"; \
	fi
	@echo "installed $(PROG) in $(DESTDIR)$(BINDIR) and md-table-formatter.1 in $(DESTDIR)$(MANDIR)"

uninstall: ## remove the installed program and man page
	rm -f "$(DESTDIR)$(BINDIR)/$(PROG)" "$(INSTALLED_MAN)"
	@echo "removed $(PROG) from $(DESTDIR)$(BINDIR) and md-table-formatter.1 from $(DESTDIR)$(MANDIR)"

clean: ## remove generated files
	rm -rf $(BUILDDIR) $(BOOKDIR)/book
