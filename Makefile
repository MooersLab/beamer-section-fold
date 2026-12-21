# Makefile for beamer-section-fold
#
# Run "make help" for the list of targets.

PACKAGE = beamer-section-fold

# Installation directories
PREFIX ?= /usr/local
INFODIR ?= $(PREFIX)/share/info
USER_INFODIR ?= $(HOME)/.local/share/info

# Tools
EMACS ?= emacs
MAKEINFO ?= makeinfo
INSTALL ?= install
INSTALL_INFO ?= install-info
PYTHON ?= python3
CODESPELL ?= codespell

# Files
ELISP_SRC = $(PACKAGE).el
ELISP_TEST = $(PACKAGE)-test.el
ELISP_FILES = $(ELISP_SRC) $(ELISP_TEST)
TEXINFO_SRC = $(PACKAGE).texi
TEXINFO_DEPS = $(TEXINFO_SRC) doc/fdl-1.3.texi
INFO_FILE = $(PACKAGE).info
DOC_FILES = README.md CHANGELOG.md CONTRIBUTING.md INSTALLATION-GUIDE.md \
            $(PACKAGE)-documentation.org $(TEXINFO_SRC)

# Prefer a source file over a stale byte-compiled one.
BATCH = $(EMACS) -Q --batch -L . --eval '(setq load-prefer-newer t)'

.PHONY: all info verify install install-user uninstall uninstall-user \
        test compile lint format format-check spell linkcheck check \
        clean clean-elc distclean help

all: info

## Documentation

info: $(INFO_FILE)

$(INFO_FILE): $(TEXINFO_DEPS)
	$(MAKEINFO) --no-split $(TEXINFO_SRC) -o $(INFO_FILE)

# Build the manual into a scratch file and fail on any warning.
verify:
	@$(MAKEINFO) --no-split $(TEXINFO_SRC) -o /dev/null 2>verify.log; \
	  status=$$?; cat verify.log; \
	  if [ $$status -ne 0 ] || [ -s verify.log ]; then rm -f verify.log; exit 1; fi; \
	  rm -f verify.log
	@echo "verify: the Texinfo source builds without warnings"

install: $(INFO_FILE)
	$(INSTALL) -d $(INFODIR)
	$(INSTALL) -m 644 $(INFO_FILE) $(INFODIR)/
	$(INSTALL_INFO) --info-dir=$(INFODIR) $(INFODIR)/$(INFO_FILE)
	@echo "Read the manual with: C-h i m Beamer Section Fold RET"

uninstall:
	-$(INSTALL_INFO) --delete --info-dir=$(INFODIR) $(INFODIR)/$(INFO_FILE)
	rm -f $(INFODIR)/$(INFO_FILE)

install-user: $(INFO_FILE)
	$(MAKE) install INFODIR=$(USER_INFODIR)
	@echo "Add this to your init file if the manual is not listed:"
	@echo "  (add-to-list 'Info-directory-list (expand-file-name \"~/.local/share/info\"))"

uninstall-user:
	$(MAKE) uninstall INFODIR=$(USER_INFODIR)

## Tests and checks

test:
	$(BATCH) -l $(ELISP_TEST) -f ert-run-tests-batch-and-exit

# The byte compiler is the nearest thing to a type checker for Emacs
# Lisp.  Every warning is an error.
compile:
	$(BATCH) --eval '(setq byte-compile-error-on-warn t)' \
	  -f batch-byte-compile $(ELISP_FILES)

lint:
	$(BATCH) -l scripts/lint.el $(ELISP_FILES)

format:
	$(BATCH) -l $(ELISP_TEST) -l scripts/format.el --fix $(ELISP_FILES)

format-check:
	$(BATCH) -l $(ELISP_TEST) -l scripts/format.el $(ELISP_FILES)

spell:
	$(CODESPELL) $(ELISP_FILES) $(DOC_FILES) Makefile scripts

linkcheck:
	$(PYTHON) scripts/check-links.py $(DOC_FILES)

check: compile test lint format-check verify spell linkcheck
	@echo "check: all checks passed"

## Cleaning

clean:
	rm -f *.aux *.cp *.cps *.fn *.fns *.ky *.kys *.log *.pg *.toc *.tp *.vr *.vrs

clean-elc:
	rm -f *.elc

# The Info file is kept in the repository, so distclean leaves it alone.
distclean: clean clean-elc

help:
	@echo "beamer-section-fold - Makefile targets"
	@echo ""
	@echo "  Documentation"
	@echo "    make info            Build the Info manual"
	@echo "    make verify          Build the manual and fail on warnings"
	@echo "    make install-user    Install the manual in $(USER_INFODIR)"
	@echo "    make uninstall-user  Remove it again"
	@echo "    make install         Install the manual in $(INFODIR)"
	@echo "    make uninstall       Remove it again"
	@echo ""
	@echo "  Tests and checks"
	@echo "    make test            Run the ERT test suite"
	@echo "    make compile         Byte-compile with warnings as errors"
	@echo "    make lint            Run checkdoc, package-lint, and relint"
	@echo "    make format-check    Check indentation and trailing white space"
	@echo "    make format          Fix indentation and trailing white space"
	@echo "    make spell           Check spelling with codespell"
	@echo "    make linkcheck       Check local and web links in the docs"
	@echo "    make check           Run all of the above"
	@echo ""
	@echo "  Cleaning"
	@echo "    make clean           Remove TeX build files"
	@echo "    make clean-elc       Remove byte-compiled files"
	@echo "    make distclean       Both of the above"
