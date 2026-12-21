# Installation and Setup Guide for Beamer Section Fold

This guide provides detailed instructions for installing and configuring beamer-section-fold version 2.0.

## Package Overview

Beamer Section Fold is an Emacs minor mode that provides hierarchical folding capabilities for LaTeX Beamer presentations based on `\section{}` and `\subsection{}` headlines.

### Version 2.0 Features

- **Section folding**: Collapse content between `\section{}` commands
- **Subsection folding**: Independently collapse content between `\subsection{}` commands
- **Hierarchical structure**: Section folds include all subsections within them
- **Visual indicators**: `[...]` for sections, `[...subsection]` for subsections
- **Intelligent toggle**: Automatically detects section vs. subsection at point
- **Complete navigation**: Move between both sections and subsections

## Files Included

| File | Description |
|------|-------------|
| `beamer-section-fold.el` | Main package (v2.0) |
| `beamer-section-fold-test.el` | Test suite (112 tests) |
| `beamer-section-fold.texi` | Texinfo documentation source |
| `beamer-section-fold-documentation.org` | Org-mode documentation |
| `Makefile` | Build automation |
| `README.md` | User documentation |
| `CONTRIBUTING.md` | Contributor guidelines |
| `CHANGELOG.md` | Version history |
| `INSTALLATION-GUIDE.md` | This file |

## Quick Installation

### Step 1: Download/Clone the Repository

```bash
git clone https://github.com/MooersLab/beamer-section-fold.git
cd beamer-section-fold
```

### Step 2: Add to Your Emacs Configuration

Add to your `~/.emacs.d/init.el` or `~/.emacs`:

```elisp
;; Add the directory to load-path
(add-to-list 'load-path "/path/to/beamer-section-fold")

;; Load the package
(require 'beamer-section-fold)

;; Automatically enable for beamer documents
(add-hook 'LaTeX-mode-hook 'beamer-section-fold-setup)
(add-hook 'latex-mode-hook 'beamer-section-fold-setup)
```

### Step 3: Restart Emacs

Restart Emacs or evaluate the configuration with `M-x eval-buffer`.

### Step 4: Verify Installation

1. Open a Beamer `.tex` file
2. Check for ` BmrFold` in the mode line
3. Press `C-c s f` to fold all sections

## Alternative Installation Methods

### Using use-package

```elisp
(use-package beamer-section-fold
  :load-path "/path/to/beamer-section-fold"
  :hook ((LaTeX-mode . beamer-section-fold-setup)
         (latex-mode . beamer-section-fold-setup)))
```

### Using straight.el

```elisp
(use-package beamer-section-fold
  :straight (beamer-section-fold
             :type git
             :host github
             :repo "MooersLab/beamer-section-fold")
  :hook ((LaTeX-mode . beamer-section-fold-setup)
         (latex-mode . beamer-section-fold-setup)))
```

### From MELPA (when available)

```elisp
(use-package beamer-section-fold
  :ensure t
  :hook ((LaTeX-mode . beamer-section-fold-setup)
         (latex-mode . beamer-section-fold-setup)))
```

## Building the INFO Documentation

The package includes comprehensive documentation in GNU Info format.

### Build the Info File

```bash
cd /path/to/beamer-section-fold
make info
```

This creates `beamer-section-fold.info` from the Texinfo source.

### Installation Options

#### Option A: User Installation (Recommended)

```bash
make install-user
```

Then add to your Emacs configuration:

```elisp
(add-to-list 'Info-directory-list 
             (expand-file-name "~/.local/share/info"))
```

#### Option B: System-Wide Installation

```bash
sudo make install
```

#### Option C: Temporary Access

In Emacs, directly open the Info file:

```
C-u C-h i /path/to/beamer-section-fold/beamer-section-fold.info RET
```

### Access the Documentation

After installation, access the manual in Emacs:

```
C-h i m Beamer Section Fold RET
```

Or browse from the main Info directory with `C-h i`.

## Running the Test Suite

The package includes a comprehensive test suite with 112 tests.

### Interactive Testing

```elisp
;; Load the test file
(load-file "/path/to/beamer-section-fold-test.el")

;; Run all tests
M-x beamer-section-fold-test-run-all
```

### Command-Line Testing

```bash
cd /path/to/beamer-section-fold
make test
```

Or manually:

```bash
emacs -batch -l ert \
      -l beamer-section-fold.el \
      -l beamer-section-fold-test.el \
      -f ert-run-tests-batch-and-exit
```

## Makefile Targets

The Makefile provides several useful targets:

| Target | Description |
|--------|-------------|
| `make` | Build the Info file |
| `make info` | Build the Info file |
| `make install` | Install system-wide (requires sudo) |
| `make install-user` | Install to user directory |
| `make uninstall` | Remove from system |
| `make uninstall-user` | Remove from user directory |
| `make test` | Run the test suite |
| `make verify` | Build the Info file and fail on warnings |
| `make check` | Run the tests, byte compiler, linters, format check, spell check, and link check |
| `make clean` | Remove build artifacts |
| `make help` | Show all available targets |

## Configuration

### Optional Face Customization

```elisp
;; Customize section fold appearance
(custom-set-faces
 '(beamer-section-fold-face ((t (:background "light blue" :extend t)))))

;; Customize subsection fold appearance
(custom-set-faces
 '(beamer-subsection-fold-face ((t (:background "light gray" :extend t)))))
```

### Custom Key Bindings

```elisp
(with-eval-after-load 'beamer-section-fold
  ;; Custom section bindings
  (define-key beamer-section-fold-mode-map (kbd "C-c f") 
    'beamer-section-fold-all)
  (define-key beamer-section-fold-mode-map (kbd "C-c u") 
    'beamer-section-fold-unfold-all)
  
  ;; Use TAB for toggle
  (define-key beamer-section-fold-mode-map (kbd "TAB") 
    'beamer-section-fold-toggle-at-point))
```

## Key Bindings Reference

### Section Commands

| Key | Command | Description |
|-----|---------|-------------|
| `C-c s f` | `beamer-section-fold-all` | Fold all sections |
| `C-c s u` | `beamer-section-fold-unfold-all` | Unfold all sections |
| `C-c s t` | `beamer-section-fold-toggle-at-point` | Toggle section/subsection |
| `C-c s n` | `beamer-section-fold-next-section` | Next section |
| `C-c s p` | `beamer-section-fold-previous-section` | Previous section |

### Subsection Commands

| Key | Command | Description |
|-----|---------|-------------|
| `C-c s s f` | `beamer-section-fold-subsection-fold-all` | Fold all subsections |
| `C-c s s u` | `beamer-section-fold-subsection-unfold-all` | Unfold all subsections |
| `C-c s s t` | `beamer-section-fold-toggle-at-point` | Toggle subsection |
| `C-c s s n` | `beamer-section-fold-next-subsection` | Next subsection |
| `C-c s s p` | `beamer-section-fold-previous-subsection` | Previous subsection |

## Verification Checklist

After installation, verify everything is working:

- [ ] Package loads without errors
- [ ] Mode activates on Beamer files (check for ` BmrFold` in mode line)
- [ ] `C-c s f` folds all sections
- [ ] `C-c s u` unfolds all sections
- [ ] `C-c s t` toggles fold at point
- [ ] `C-c s s f` folds all subsections
- [ ] `C-c s s u` unfolds all subsections
- [ ] Navigation commands work (`C-c s n`, `C-c s p`, `C-c s s n`, `C-c s s p`)
- [ ] Visual indicators appear correctly
- [ ] Info documentation accessible via `C-h i`
- [ ] Test suite passes (`make test`)

## Troubleshooting

### Mode Does Not Activate

1. Check that your document has `\documentclass{beamer}`
2. Verify the hook is added to your init file
3. Manually enable with `M-x beamer-section-fold-mode`

### Commands Do Not Work

1. Verify mode is enabled (check mode line for ` BmrFold`)
2. Check for conflicting keybindings with `C-h k C-c s f`
3. Try running commands via `M-x beamer-section-fold-all`

### Documentation Not Found

1. Rebuild with `make info`
2. Reinstall with `make install-user`
3. Verify Info-directory-list includes the install path

## Support

- **Issues**: https://github.com/MooersLab/beamer-section-fold/issues
- **Email**: blaine-mooers@ou.edu

## Version History

- **2.0.2** (2026-12-20): Readability refactor with no change in behavior; 112 tests; rewritten Info manual; LICENSE files
- **2.0.1** (2026-12-19): Bug fixes for fold indicators, toggling, and headline detection; support for `\section[Short]{Long}`; requires Emacs 27.1
- **2.0** (2024-12-21): Added subsection support, hierarchical folding, expanded tests
- **1.0** (2024-12-20): Initial release with section folding

---

Happy folding! 📊✨
