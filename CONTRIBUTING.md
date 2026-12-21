# Contributing to Beamer Section Fold

Thank you for your interest in contributing to Beamer Section Fold! This document provides guidelines for contributing to the project.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [How to Contribute](#how-to-contribute)
- [Development Setup](#development-setup)
- [Coding Guidelines](#coding-guidelines)
- [Testing](#testing)
- [Documentation](#documentation)
- [Pull Request Process](#pull-request-process)

## Code of Conduct

This project adheres to a code of conduct. By participating, you are expected to uphold this code. Please be respectful and constructive in all interactions.

## Getting Started

1. **Fork the repository** on GitHub
2. **Clone your fork** locally:
   ```bash
   git clone https://github.com/YOUR-USERNAME/beamer-section-fold.git
   cd beamer-section-fold
   ```
3. **Add upstream remote**:
   ```bash
   git remote add upstream https://github.com/MooersLab/beamer-section-fold.git
   ```

## How to Contribute

### Reporting Bugs

Before creating bug reports, please check existing issues. When you create a bug report, include as many details as possible:

**Bug Report Template:**
```markdown
**Emacs Version**: [e.g., 28.2]
**Operating System**: [e.g., Ubuntu 22.04, macOS 13.0]
**LaTeX Mode**: [latex-mode or LaTeX-mode (AUCTeX)]
**Package Version**: [1.0, 2.0, 2.0.1, or 2.0.2]

**Description**:
A clear description of the bug.

**Steps to Reproduce**:
1. Open a beamer file
2. Run command X
3. See error

**Expected Behavior**:
What you expected to happen.

**Actual Behavior**:
What actually happened.

**Affected Feature**:
- [ ] Section folding
- [ ] Subsection folding
- [ ] Toggle functionality
- [ ] Navigation
- [ ] Other (describe)

**Minimal Example**:
```latex
\documentclass{beamer}
% Minimal code that reproduces the issue
\section{Test Section}
\subsection{Test Subsection}
```

**Error Messages** (if any):
```
Error message here
```
```

### Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion, provide:

- **Clear title** and description
- **Use case**: Why this enhancement would be useful
- **Proposed solution**: How you envision it working
- **Alternatives considered**: Other approaches you have thought about
- **Scope**: Does this affect sections, subsections, or both?

### Your First Code Contribution

Unsure where to begin? Look for issues tagged with:
- `good first issue` - Good for newcomers
- `help wanted` - Extra attention needed
- `documentation` - Improvements to documentation

## Development Setup

### Prerequisites

- Emacs 27.1 or later
- Git
- makeinfo (for building documentation)
- GNU Make

### Setting Up Development Environment

```bash
# Clone your fork
git clone https://github.com/YOUR-USERNAME/beamer-section-fold.git
cd beamer-section-fold

# Create a branch for your feature
git checkout -b feature/your-feature-name

# Load the package in Emacs for testing
# Add to your init file temporarily:
(add-to-list 'load-path "/path/to/beamer-section-fold")
(require 'beamer-section-fold)
(add-hook 'LaTeX-mode-hook 'beamer-section-fold-setup)
```

### Building Documentation

```bash
# Build Info file
make info

# Install locally for testing
make install-user
```

## Coding Guidelines

### Emacs Lisp Style

Follow the [Emacs Lisp Style Guide](https://www.gnu.org/software/emacs/manual/html_node/elisp/Tips.html):

1. **File Header**:
   ```elisp
   ;;; package-name.el --- Brief description -*- lexical-binding: t; -*-
   
   ;; Copyright (C) 2024 Author Name
   
   ;; Author: Your Name <your.email@example.com>
   ;; Version: 2.0.2
   ;; Package-Requires: ((emacs "27.1"))
   ;; Keywords: tex, convenience
   ;; URL: https://github.com/MooersLab/beamer-section-fold
   ```

2. **Docstrings**:
   - Every function and variable must have a docstring
   - First line should be a complete sentence
   - Use imperative mood ("Do X" not "Does X")
   ```elisp
   (defun beamer-section-fold-all ()
     "Fold all sections in the buffer.
   
   This collapses all content between \\section{} commands,
   leaving only the section headlines visible. Note that folding
   a section also hides all subsections within it."
     (interactive)
     ...)
   ```

3. **Naming Conventions**:
   - Use `beamer-section-fold-` prefix for all public functions
   - Use `beamer-section-fold--` prefix for internal functions (double dash)
   - Use descriptive names: `beamer-section-fold-toggle-at-point` not `bsf-toggle`
   - For subsection-specific functions, include "subsection" in the name

4. **Code Formatting**:
   - Maximum 80 characters per line when practical
   - 2 spaces for indentation
   - No trailing whitespace
   - Use `checkdoc` to validate docstrings:
     ```elisp
     M-x checkdoc
     ```

5. **Comments**:
   - Use `;;; ` for section headings
   - Use `;; ` for inline comments
   - Use `;` for end-of-line comments
   ```elisp
   ;;; Section Functions
   
   ;; This is an inline comment explaining the following code
   (defun my-function ()
     (do-something))  ; End-of-line comment
   
   ;;; Subsection Functions
   ```

### Package Structure

```
beamer-section-fold/
├── beamer-section-fold.el              # Main package
├── beamer-section-fold-test.el         # Test suite
├── beamer-section-fold.texi            # Documentation source
├── beamer-section-fold-documentation.org # Org-mode documentation
├── Makefile                            # Build automation
├── README.md                           # User documentation
├── CONTRIBUTING.md                     # This file
├── CHANGELOG.md                        # Version history
├── INSTALLATION-GUIDE.md               # Setup guide
└── .gitignore                          # Git ignore rules
```

### Code Organization

The main package file is organized into these sections:

1. **Header and Commentary** - Package metadata and usage documentation
2. **Variables** - Buffer-local variables and faces
3. **Helper Functions** - Internal utility functions
4. **Section Functions** - Section-specific folding operations
5. **Subsection Functions** - Subsection-specific folding operations
6. **Toggle Function** - Unified toggle for both types
7. **Navigation Functions** - Movement between sections/subsections
8. **Mode Definition** - Keymap and minor mode setup

## Testing

### Writing Tests

All new features must include tests. We use ERT (Emacs Lisp Regression Testing).

**Test Naming Convention**:
```elisp
(ert-deftest beamer-section-fold-test-CATEGORY-DESCRIPTION ()
  "Brief description of what this test verifies."
  ...)
```

**Test Categories**:
- Unit tests: Test individual functions
- Integration tests: Test multiple components together
- Edge cases: Test boundary conditions
- Hierarchical tests: Test section/subsection interactions

**Example Test for Section**:
```elisp
(ert-deftest beamer-section-fold-test-toggle-fold-on-section-line ()
  "Test toggling fold on a section."
  (beamer-section-fold-test-with-buffer test-content
    (beamer-section-fold-test--goto-section "Introduction")
    ;; Initially not folded
    (should-not (beamer-section-fold-test--section-folded-p))
    ;; Toggle to fold
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--section-folded-p))
    ;; Toggle to unfold
    (beamer-section-fold-toggle-at-point)
    (should-not (beamer-section-fold-test--section-folded-p))))
```

**Example Test for Subsection**:
```elisp
(ert-deftest beamer-section-fold-test-fold-subsection-at-point-valid ()
  "Test folding a subsection when point is on subsection line."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold-subsection-at-point)
      (should (> (beamer-section-fold-test--count-overlays) overlay-count-before))
      (should (beamer-section-fold-test--subsection-folded-p)))))
```

**Example Hierarchical Test**:
```elisp
(ert-deftest beamer-section-fold-test-mixed-section-subsection-folding ()
  "Test mixing section and subsection folding operations."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    ;; Fold one section
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    ;; Fold subsections in another section
    (beamer-section-fold-test--goto-subsection "Data Collection")
    (beamer-section-fold-subsection-at-point)
    ;; Should have both types of folds
    (should (= (beamer-section-fold-test--count-overlays-by-type 'section) 1))
    (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection) 1))))
```

### Running Tests

```bash
# Run all tests
make test

# Run the tests and every other check (byte compiler, checkdoc,
# formatting, spelling, links, and the Info manual)
make check

# Or manually
emacs -batch -l ert \
      -l beamer-section-fold.el \
      -l beamer-section-fold-test.el \
      -f ert-run-tests-batch-and-exit
```

### Test Coverage

The current test suite has 112 tests. Aim for comprehensive coverage:

- ✅ All public functions tested
- ✅ Section-specific operations
- ✅ Subsection-specific operations
- ✅ Hierarchical interactions
- ✅ Edge cases covered
- ✅ Error conditions handled
- ✅ Integration scenarios verified
- ✅ Performance with large documents

### Required Test Categories for New Features

When adding features, ensure you include:

1. **Unit tests** for the core functionality
2. **Integration tests** for interaction with existing features
3. **Edge case tests** (empty content, special characters, etc.)
4. **Hierarchical tests** if the feature affects section/subsection relationships

## Documentation

### Updating Documentation

When adding features, update:

1. **Docstrings**: In the code itself
2. **README.md**: User-facing documentation
3. **INFO manual**: Comprehensive reference (`beamer-section-fold.texi`)
4. **CHANGELOG**: Document changes
5. **Org documentation**: Update `beamer-section-fold-documentation.org`

### Texinfo Documentation

The Info manual is written in Texinfo format. Key sections:

```texinfo
@node NodeName
@chapter Chapter Title

@section Section Title

@table @kbd
@item C-c s f
@findex beamer-section-fold-all
Description of command

@item C-c s s f
@findex beamer-section-fold-subsection-fold-all
Description of subsection command
@end table
```

Build and test documentation:
```bash
make info
makeinfo --no-split beamer-section-fold.texi -o /dev/null  # Check for errors
```

## Pull Request Process

### Before Submitting

1. **Update your fork**:
   ```bash
   git fetch upstream
   git rebase upstream/main
   ```

2. **Run tests**:
   ```bash
   make test
   ```

3. **Check code style**:
   ```elisp
   M-x checkdoc
   M-x package-lint-current-buffer  # if you have package-lint installed
   ```

4. **Update documentation**:
   - Add docstrings
   - Update README if needed
   - Update INFO manual for significant features
   - Update CHANGELOG

5. **Commit with clear messages**:
   ```bash
   git commit -m "Add feature: brief description
   
   Longer explanation of what this commit does and why.
   
   Fixes #123"
   ```

### Submitting Pull Request

1. **Push to your fork**:
   ```bash
   git push origin feature/your-feature-name
   ```

2. **Create pull request** on GitHub

3. **PR Description Template**:
   ```markdown
   ## Description
   Brief description of changes
   
   ## Type of Change
   - [ ] Bug fix
   - [ ] New feature
   - [ ] Documentation update
   - [ ] Performance improvement
   
   ## Affected Components
   - [ ] Section folding
   - [ ] Subsection folding
   - [ ] Navigation
   - [ ] Toggle functionality
   - [ ] Other
   
   ## Testing
   - [ ] Tests pass locally
   - [ ] Added tests for new functionality
   - [ ] Tested section operations
   - [ ] Tested subsection operations
   - [ ] Tested hierarchical interactions
   - [ ] Tested with multiple Emacs versions (if applicable)
   
   ## Checklist
   - [ ] Code follows project style guidelines
   - [ ] Documentation updated
   - [ ] CHANGELOG updated (if applicable)
   - [ ] No new warnings from checkdoc or package-lint
   
   ## Related Issues
   Fixes #(issue number)
   ```

### Review Process

1. Maintainer will review your PR
2. Address any feedback
3. Once approved, maintainer will merge

### After Merge

1. **Update your fork**:
   ```bash
   git checkout main
   git pull upstream main
   git push origin main
   ```

2. **Delete feature branch**:
   ```bash
   git branch -d feature/your-feature-name
   git push origin --delete feature/your-feature-name
   ```

## MELPA Submission Guidelines

When preparing for MELPA submission, ensure:

### Package Headers

```elisp
;;; beamer-section-fold.el --- Fold beamer presentations by section and subsection -*- lexical-binding: t; -*-

;; Copyright (C) 2024 Blaine Mooers

;; Author: Blaine Mooers <blaine-mooers@ou.edu>
;; Version: 2.0.2
;; Package-Requires: ((emacs "27.1"))
;; Keywords: tex, convenience
;; URL: https://github.com/MooersLab/beamer-section-fold

;;; Commentary:
;; Brief overview of package functionality
;;; Code:
```

### Requirements

- [ ] Package follows naming conventions
- [ ] All functions prefixed with package name
- [ ] Docstrings for all public functions
- [ ] `package-lint` passes
- [ ] `checkdoc` passes
- [ ] Tests included (112 tests)
- [ ] README.md present
- [ ] GPL-compatible license

### Testing MELPA Recipe

```elisp
;; Test recipe
(beamer-section-fold
 :fetcher github
 :repo "MooersLab/beamer-section-fold")
```

## Questions?

If you have questions:
- Check existing [documentation](README.md)
- Search [existing issues](https://github.com/MooersLab/beamer-section-fold/issues)
- Open a new issue with the `question` label

## Thank You!

Your contributions make this project better for everyone. Thank you for taking the time to contribute!
