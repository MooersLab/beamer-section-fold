# Makefile for Beamer Section Fold documentation
# Version 2.0

# Installation directories
PREFIX ?= /usr/local
INFODIR ?= $(PREFIX)/share/info
EMACS ?= emacs

# Source files
TEXINFO_SRC = beamer-section-fold.texi
INFO_FILE = beamer-section-fold.info
ELISP_FILES = beamer-section-fold.el beamer-section-fold-test.el

# Tools
MAKEINFO = makeinfo
INSTALL = install
INSTALL_INFO = install-info

.PHONY: all info clean install uninstall test check verify help

# Default target
all: info

# Build the Info file
info: $(INFO_FILE)

$(INFO_FILE): $(TEXINFO_SRC)
	$(MAKEINFO) $(TEXINFO_SRC) -o $(INFO_FILE)
	@echo "Info file created: $(INFO_FILE)"
	@echo "Beamer Section Fold v2.0 documentation built successfully."

# Install the Info file system-wide
install: $(INFO_FILE)
	@echo "Installing Info file to $(INFODIR)..."
	$(INSTALL) -d $(INFODIR)
	$(INSTALL) -m 644 $(INFO_FILE) $(INFODIR)/
	@if command -v $(INSTALL_INFO) >/dev/null 2>&1; then \
		$(INSTALL_INFO) --info-dir=$(INFODIR) $(INFODIR)/$(INFO_FILE); \
		echo "Info file registered in $(INFODIR)/dir"; \
	else \
		echo "install-info not found. You may need to manually update the Info directory."; \
	fi
	@echo "Installation complete!"
	@echo "You can now access the manual with: C-h i m Beamer Section Fold"

# Uninstall the Info file
uninstall:
	@echo "Uninstalling Info file from $(INFODIR)..."
	@if command -v $(INSTALL_INFO) >/dev/null 2>&1; then \
		$(INSTALL_INFO) --delete --info-dir=$(INFODIR) $(INFODIR)/$(INFO_FILE) 2>/dev/null || true; \
		echo "Info file unregistered from $(INFODIR)/dir"; \
	fi
	rm -f $(INFODIR)/$(INFO_FILE)
	@echo "Uninstallation complete!"

# Install locally in user's home directory
install-user: $(INFO_FILE)
	@echo "Installing Info file to user directory..."
	$(INSTALL) -d ~/.local/share/info
	$(INSTALL) -m 644 $(INFO_FILE) ~/.local/share/info/
	@if command -v $(INSTALL_INFO) >/dev/null 2>&1; then \
		$(INSTALL_INFO) --info-dir=~/.local/share/info ~/.local/share/info/$(INFO_FILE) 2>/dev/null || true; \
		echo "Info file registered in ~/.local/share/info/dir"; \
	fi
	@echo ""
	@echo "Installation complete!"
	@echo "Add the following to your Emacs init file to access the manual:"
	@echo ""
	@echo '  (add-to-list '\''Info-directory-list (expand-file-name "~/.local/share/info"))'
	@echo ""
	@echo "Then access with: C-h i m Beamer Section Fold"

# Run the test suite (60+ tests for v2.0)
test check: $(ELISP_FILES)
	@echo "Running Beamer Section Fold v2.0 test suite (60+ tests)..."
	@echo "Testing section folding, subsection folding, and hierarchical operations..."
	$(EMACS) -batch -l ert \
		-l beamer-section-fold.el \
		-l beamer-section-fold-test.el \
		-f ert-run-tests-batch-and-exit

# Clean build artifacts
clean:
	rm -f $(INFO_FILE)
	rm -f *.aux *.cp *.fn *.ky *.log *.pg *.toc *.tp *.vr *.cps *.fns
	@echo "Cleaned build artifacts"

# Verify the Info file
verify: $(INFO_FILE)
	@echo "Verifying Info file..."
	$(MAKEINFO) --no-split --no-warn $(TEXINFO_SRC) -o /dev/null
	@echo "Info file is valid!"

# Byte-compile the Elisp files
compile:
	@echo "Byte-compiling Elisp files..."
	$(EMACS) -batch \
		-f batch-byte-compile beamer-section-fold.el
	@echo "Compilation complete!"

# Clean compiled files
clean-elc:
	rm -f *.elc
	@echo "Removed compiled Elisp files"

# Full clean
distclean: clean clean-elc
	@echo "Full clean complete"

# Display help
help:
	@echo "Beamer Section Fold v2.0 - Makefile targets:"
	@echo ""
	@echo "  Building:"
	@echo "    make              - Build the Info file"
	@echo "    make info         - Build the Info file"
	@echo "    make compile      - Byte-compile Elisp files"
	@echo ""
	@echo "  Installation:"
	@echo "    make install      - Install Info file system-wide (requires sudo)"
	@echo "    make install-user - Install Info file to user directory (~/.local/share/info)"
	@echo "    make uninstall    - Uninstall the Info file from system"
	@echo ""
	@echo "  Testing:"
	@echo "    make test         - Run the test suite (60+ tests)"
	@echo "    make verify       - Verify the Info file is valid"
	@echo ""
	@echo "  Cleaning:"
	@echo "    make clean        - Remove Info and build artifacts"
	@echo "    make clean-elc    - Remove byte-compiled files"
	@echo "    make distclean    - Full clean (Info + compiled files)"
	@echo ""
	@echo "  Help:"
	@echo "    make help         - Show this help message"
	@echo ""
	@echo "Variables:"
	@echo "  PREFIX=$(PREFIX)"
	@echo "  INFODIR=$(INFODIR)"
	@echo "  EMACS=$(EMACS)"
	@echo ""
	@echo "Version 2.0 Features:"
	@echo "  - Section folding (C-c s f/u/t/n/p)"
	@echo "  - Subsection folding (C-c s s f/u/t/n/p)"
	@echo "  - Hierarchical structure support"
	@echo "  - 60+ comprehensive tests"
