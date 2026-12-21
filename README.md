# Beamer Section Fold

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Images: CC BY 4.0](https://img.shields.io/badge/Images-CC%20BY%204.0-lightgrey.svg)](images/LICENSE)
[![Emacs 27.1+](https://img.shields.io/badge/Emacs-27.1%2B-purple.svg)](https://www.gnu.org/software/emacs/)

An Emacs minor mode for folding beamer presentations by section and subsection, making it easier to navigate and edit large LaTeX beamer documents. 
You may also be interested in navigating your beamer slide show using a pulldown menu for your slideshow generated with the [latex-index-pulldown](https://github.com/MooersLab/latex-index-pulldown-el) package.

![Folded beamer sections in Emacs beside the TOC pulldown menu from latex-index-pulldown](images/pulldown.png)

*Folded sections in the buffer, with the TOC pulldown menu from latex-index-pulldown open on the right.*



## Features

- **Section-based folding**: Fold all content between `\section{}` commands
- **Subsection-based folding**: Fold content between `\subsection{}` commands independently
- **Short titles**: Headlines with an optional short title, such as `\section[Short]{Long}`, are recognized
- **Hierarchical structure**: Folding a section hides all subsections within it
- **Visual indicators**: Clearly marked folded sections `[...]` and subsections `[...subsection]`
- **Easy navigation**: Jump between sections and subsections quickly
- **Toggle functionality**: Fold/unfold individual sections, subsections, or all at once
- **Isearch integration**: Searching automatically reveals folded content
- **Clean interface**: Minimal visual clutter with intuitive commands

## Table of Contents

- [Demo](#demo)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Usage](#usage)
- [Commands and Keybindings](#commands-and-keybindings)
- [Configuration](#configuration)
- [Documentation](#documentation)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [Related packages](#related-packages)
- [License](#license)
- [Update history](#update-history)

## Demo

![Animation of folding all sections, toggling one section, and folding all subsections](images/demo.gif)

*The main commands on the sample presentation from the tutorial below. The bar under the window shows each key sequence.*

![A beamer file in Emacs with every section folded and marked with the fold indicator](images/foldedSections.png)

*A beamer slideshow after `C-c s f`. Each section collapses to its headline, followed by the `[...]` indicator. The first headline uses the optional short title form, `\section[Title]{Title slide}`.*

The same steps in text form are below.

Before folding:
```latex
\documentclass{beamer}

\section{Introduction}
\begin{frame}
\frametitle{Welcome}
A lot of content here...
\end{frame}

\subsection{Background}
\begin{frame}
\frametitle{Context}
Background content...
\end{frame}

\subsection{Motivation}
\begin{frame}
\frametitle{Why}
Motivation content...
\end{frame}

\section{Methods}
\begin{frame}
\frametitle{Our Approach}
More content...
\end{frame}

\section{Results}
\begin{frame}
\frametitle{Findings}
Even more content...
\end{frame}
```

After pressing `C-c s f` (fold all sections):
```latex
\documentclass{beamer}

\section{Introduction} [...]

\section{Methods} [...]

\section{Results} [...]
```

After unfolding sections and pressing `C-c s s f` (fold all subsections):
```latex
\documentclass{beamer}

\section{Introduction}
\begin{frame}
\frametitle{Welcome}
A lot of content here...
\end{frame}

\subsection{Background} [...subsection]

\subsection{Motivation} [...subsection]

\section{Methods}
\begin{frame}
\frametitle{Our Approach}
More content...
\end{frame}

\section{Results}
\begin{frame}
\frametitle{Findings}
Even more content...
\end{frame}
```

## Installation

### Prerequisites

- Emacs 27.1 or later
- LaTeX mode (built-in `latex-mode` or AUCTeX's `LaTeX-mode`)

### Method 1: Manual Installation

1. Clone this repository:
   ```bash
   git clone https://github.com/MooersLab/beamer-section-fold.git
   cd beamer-section-fold
   ```

2. Add to your Emacs configuration (`~/.emacs.d/init.el` or `~/.emacs`):
   ```elisp
   ;; Add the directory to load-path
   (add-to-list 'load-path "/path/to/beamer-section-fold")
   
   ;; Load the package
   (require 'beamer-section-fold)
   
   ;; Automatically enable for beamer documents
   (add-hook 'LaTeX-mode-hook 'beamer-section-fold-setup)
   (add-hook 'latex-mode-hook 'beamer-section-fold-setup)
   ```

3. Restart Emacs or evaluate the configuration.

### Method 2: Using `use-package`

```elisp
(use-package beamer-section-fold
  :load-path "/path/to/beamer-section-fold"
  :hook ((LaTeX-mode . beamer-section-fold-setup)
         (latex-mode . beamer-section-fold-setup)))
```

### Method 3: Using `straight.el`

```elisp
(use-package beamer-section-fold
  :straight (beamer-section-fold
             :type git
             :host github
             :repo "MooersLab/beamer-section-fold")
  :hook ((LaTeX-mode . beamer-section-fold-setup)
         (latex-mode . beamer-section-fold-setup)))
```

### Method 4: From MELPA (when available)

The package is not on MELPA yet. The following form will work once it is.

```elisp
(use-package beamer-section-fold
  :ensure t
  :hook ((LaTeX-mode . beamer-section-fold-setup)
         (latex-mode . beamer-section-fold-setup)))
```

## Quick Start

1. Open a beamer presentation file in Emacs
2. The mode activates automatically (look for ` BmrFold` in the mode line)
3. Press `C-c s f` to fold all sections
4. Press `C-c s t` to toggle a section or subsection at point
5. Press `C-c s u` to unfold all sections
6. Press `C-c s s f` to fold all subsections (independently of sections)

## Usage

### Tutorial: Basic Workflow

#### Step 1: Create a Sample Beamer Document

Create a file `presentation.tex`:

```latex
\documentclass{beamer}
\title{My Presentation}
\author{Your Name}

\begin{document}

\section{Introduction}
\begin{frame}
\frametitle{Welcome}
This is the introduction.
\end{frame}

\note{
Remember to welcome the audience.
}

\subsection{Background}
\begin{frame}
\frametitle{Previous Work}
Discussion of related research.
\end{frame}

\subsection{Motivation}
\begin{frame}
\frametitle{Why This Matters}
Our motivation.
\end{frame}

\section{Methods}
\begin{frame}
\frametitle{Our Approach}
Description of methodology.
\end{frame}

\subsection{Data Collection}
\begin{frame}
\frametitle{Gathering Data}
Data collection methods.
\end{frame}

\subsection{Analysis}
\begin{frame}
\frametitle{Analytical Approach}
Analysis techniques.
\end{frame}

\section{Results}
\begin{frame}
\frametitle{Findings}
Our main results.
\end{frame}

\section{Conclusion}
\begin{frame}
\frametitle{Summary}
Wrapping up.
\end{frame}

\end{document}
```

#### Step 2: Open the File

```
C-x C-f presentation.tex RET
```

The mode should activate automatically. Check for ` BmrFold` in the mode line.

#### Step 3: Fold All Sections

Press `C-c s f` (or `M-x beamer-section-fold-all`)

You should now see only the section headlines with `[...]` indicators.

#### Step 4: Navigate Between Sections

- Press `C-c s n` to move to the next section
- Press `C-c s p` to move to the previous section

![Animation of moving between folded section headlines and then between subsection headlines](images/navigate.gif)

*Moving between section headlines with `C-c s n` and `C-c s p`, then between subsection headlines with `C-c s s n` and `C-c s s p`.*

#### Step 5: Toggle a Single Section

Move your cursor to a section headline (for example, "Methods") and press `C-c s t`.

The Methods section will unfold while others remain folded.

Press `C-c s t` again to re-fold it.

Toggle also works when the cursor is in body text. It then acts on the section or subsection that holds the cursor.

![Animation of toggling a fold from a section line, from section body text, and from subsection body text](images/toggle.gif)

*Toggling from a headline, from the text of a section, and from the text of a subsection.*

#### Step 6: Working with Subsections

1. Unfold all sections first with `C-c s u`
2. Fold all subsections with `C-c s s f`
3. Navigate between subsections with `C-c s s n` and `C-c s s p`
4. Toggle individual subsections with `C-c s s t`

![The sample presentation with every subsection folded and marked with the subsection indicator](images/foldedSubsections.png)

*After `C-c s s f`. Each subsection collapses to its headline, followed by the `[...subsection]` indicator, and the section text stays visible.*

![Animation of folding all subsections, toggling one of them, and folding a whole section over them](images/subsections.gif)

*Folding all subsections, opening and closing one of them with the toggle key, and laying a section fold over folded subsections.*

### Tutorial: Hierarchical Folding Workflow

For large presentations with many sections and subsections:

1. **Overview mode**: Press `C-c s f` to fold all sections and see the document outline
2. **Focus on a section**: Navigate to a section with `C-c s n`/`C-c s p` and toggle it with `C-c s t`
3. **Focus on subsections**: Within an unfolded section, fold subsections with `C-c s s f`
4. **Work on specific subsection**: Toggle individual subsections with `C-c s s t`
5. **Return to overview**: Re-fold the section with `C-c s t`

![One section folded whole beside a section whose subsections are folded one by one](images/hierarchy.png)

*Section folds and subsection folds can be mixed. Introduction is folded as a whole section, and Methods is open with its two subsections folded.*

### Integration with Other Tools

Beamer Section Fold works well with:

- **AUCTeX**: Full compatibility with AUCTeX's LaTeX mode
- **Company/Auto-complete**: Completion works in folded sections
- **Flycheck/Flymake**: Syntax checking works across folds
- **LaTeX-Preview**: Preview math/images in folded sections
- **Isearch**: A search that lands in folded text opens that fold

![Animation of an incremental search that opens the folded section holding the match](images/isearch.gif)

*An incremental search for a word inside a folded section. The section is unfolded when the search ends there.*

## Commands and Keybindings

### Section Commands

| Keybinding | Command | Description |
|------------|---------|-------------|
| `C-c s f` | `beamer-section-fold-all` | Fold all sections |
| `C-c s u` | `beamer-section-fold-unfold-all` | Unfold all sections |
| `C-c s t` | `beamer-section-fold-toggle-at-point` | Toggle fold at point (section or subsection) |
| `C-c s n` | `beamer-section-fold-next-section` | Go to next section |
| `C-c s p` | `beamer-section-fold-previous-section` | Go to previous section |

### Subsection Commands

| Keybinding | Command | Description |
|------------|---------|-------------|
| `C-c s s f` | `beamer-section-fold-subsection-fold-all` | Fold all subsections |
| `C-c s s u` | `beamer-section-fold-subsection-unfold-all` | Unfold all subsections |
| `C-c s s t` | `beamer-section-fold-toggle-at-point` | Toggle fold at point |
| `C-c s s n` | `beamer-section-fold-next-subsection` | Go to next subsection |
| `C-c s s p` | `beamer-section-fold-previous-subsection` | Go to previous subsection |

All commands can also be called interactively:
```
M-x beamer-section-fold-all
M-x beamer-section-fold-subsection-fold-all
M-x beamer-section-fold-toggle-at-point
```

To see the key bindings from inside Emacs, press `C-h f beamer-section-fold-mode RET`.

![The Emacs help buffer for beamer-section-fold-mode with its list of key bindings](images/helpMenu.png)

*The help buffer for `beamer-section-fold-mode` lists every key binding.*

## Configuration

### Custom Keybindings

Change the default keybindings:

```elisp
(with-eval-after-load 'beamer-section-fold
  ;; Use C-c f instead of C-c s f
  (define-key beamer-section-fold-mode-map (kbd "C-c f") 
    'beamer-section-fold-all)
  
  ;; Use C-c u instead of C-c s u
  (define-key beamer-section-fold-mode-map (kbd "C-c u") 
    'beamer-section-fold-unfold-all)
  
  ;; Use TAB for toggle
  (define-key beamer-section-fold-mode-map (kbd "TAB") 
    'beamer-section-fold-toggle-at-point))
```

### Customizing Fold Appearance

Customize the faces for different fold types:

```elisp
;; Section fold indicator
(custom-set-faces
 '(beamer-section-fold-face ((t (:background "light blue" :extend t)))))

;; Subsection fold indicator
(custom-set-faces
 '(beamer-subsection-fold-face ((t (:background "light gray" :extend t)))))
```

### Manual Activation

If you prefer to activate the mode manually instead of automatically:

```elisp
;; Do not add to hooks
;; (add-hook 'LaTeX-mode-hook 'beamer-section-fold-setup)

;; Instead, activate manually when needed:
;; M-x beamer-section-fold-mode
```

### Enable for All LaTeX Files

To enable for all LaTeX files (not just beamer):

```elisp
(add-hook 'LaTeX-mode-hook 'beamer-section-fold-mode)
(add-hook 'latex-mode-hook 'beamer-section-fold-mode)
```

## Documentation

The package comes with a manual for the Emacs Info system. The Texinfo source is `beamer-section-fold.texi`, and the built manual is `beamer-section-fold.info`. The manual covers installation, every command, hierarchical folding, the rules for headlines, searching, customization, troubleshooting, and development. It has a concept index, a command and variable index, and a key index.

### Installing the Info manual

Emacs lists a manual in its Info browser when the Info file sits in a directory on `Info-directory-list` and the `dir` file of that directory has an entry for it. Think of the `dir` file as the front desk of that directory. It lists the manuals that live there.

#### Method 1: User installation (recommended)

```bash
cd /path/to/beamer-section-fold
make install-user
```

This copies the manual to `~/.local/share/info` and runs `install-info`, which adds the entry to `~/.local/share/info/dir` and leaves the entries of your other manuals alone.

Add the directory to your Emacs configuration:

```elisp
(with-eval-after-load 'info
  (add-to-list 'Info-directory-list
               (expand-file-name "~/.local/share/info")))
```

Run `make uninstall-user` to remove the manual and its entry.

#### Method 2: System-wide installation (requires sudo)

```bash
cd /path/to/beamer-section-fold
sudo make install
```

#### Method 3: Without installing

In Emacs:

```
C-u C-h i /path/to/beamer-section-fold/beamer-section-fold.info RET
```

### Reading the manual

- `C-h i m Beamer Section Fold RET` opens the manual
- `M-: (info "(beamer-section-fold)") RET` does the same from Lisp

Inside the manual:

- `SPC` - Next page
- `DEL` - Previous page
- `n` - Next node
- `p` - Previous node
- `u` - Up to parent node
- `i` - Look up a command, key, or topic in the indices
- `s` - Search
- `q` - Quit Info

### Rebuilding the manual

```bash
make info     # build beamer-section-fold.info from the Texinfo source
make verify   # build and fail on any Texinfo warning
```

## Testing

### Running the Test Suite

The package includes a test suite with 112 ERT tests.

#### Interactive Testing

1. Load the test file:
   ```elisp
   (load-file "/path/to/beamer-section-fold-test.el")
   ```

2. Run all tests:
   ```elisp
   M-x beamer-section-fold-test-run-all
   ```

   Or manually:
   ```elisp
   (ert-run-tests-interactively "^beamer-section-fold-test-")
   ```

#### Command-Line Testing

```bash
cd /path/to/beamer-section-fold
make test
```

Or manually:
```bash
emacs -Q --batch -L . \
      -l beamer-section-fold-test.el \
      -f ert-run-tests-batch-and-exit
```

#### Running Specific Tests

```elisp
;; Run a single test
(ert-run-tests-interactively 
  'beamer-section-fold-test-toggle-fold-on-section-line)

;; Run tests matching a pattern
(ert-run-tests-interactively "toggle")
(ert-run-tests-interactively "subsection")
```

### Test Coverage

The test suite covers:

- ✅ Finding section bounds
- ✅ Finding subsection bounds
- ✅ Creating and managing folds
- ✅ Folding and unfolding operations
- ✅ Toggle functionality (sections and subsections)
- ✅ Navigation commands (sections and subsections)
- ✅ Hierarchical folding behavior
- ✅ Mode activation/deactivation
- ✅ Edge cases (empty sections, special characters, etc.)
- ✅ Integration scenarios
- ✅ Performance with large documents
- ✅ Headline recognition, short titles, and commented-out headlines
- ✅ Incremental search
- ✅ Echo-area messages
- ✅ The public interface (commands and key bindings)

### Quality Checks

The `Makefile` gathers the checks that a change should pass.

| Command | What it does |
|:--------|:-------------|
| `make test` | Runs the ERT test suite |
| `make compile` | Byte-compiles both Lisp files with warnings as errors. Emacs Lisp has no separate type checker, and the byte compiler is the nearest thing |
| `make lint` | Runs `checkdoc`, and `package-lint` and `relint` when they are installed |
| `make format-check` | Checks indentation and trailing white space (`make format` fixes them) |
| `make spell` | Checks spelling with `codespell` |
| `make linkcheck` | Checks the local and web links in the documentation |
| `make verify` | Builds the Info manual and fails on any Texinfo warning |
| `make check` | Runs all of the above |

### Continuous Integration

The test suite can be integrated into CI/CD pipelines:

```yaml
# Example GitHub Actions workflow
name: Tests
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: purcell/setup-emacs@master
        with:
          version: 29.4
      - run: make compile test
```

## Troubleshooting

### Mode Not Activating

**Problem**: The mode does not activate when opening a beamer file.

**Solutions**:
1. Check for ` BmrFold` in the mode line
2. Verify your init file has the hook:
   ```elisp
   (add-hook 'LaTeX-mode-hook 'beamer-section-fold-setup)
   ```
3. Check your document has `\documentclass{beamer}`
4. Manually enable: `M-x beamer-section-fold-mode`

### Folding Not Working

**Problem**: Pressing `C-c s f` does nothing.

**Solutions**:
1. Verify the mode is enabled (check mode line)
2. Run diagnostic:
   ```elisp
   (defun beamer-fold-debug ()
     (interactive)
     (message "Mode: %s | Overlays: %d | Sections found: %d | Subsections found: %d"
              beamer-section-fold-mode
              (length beamer-section-fold-overlays)
              (let ((count 0))
                (save-excursion
                  (goto-char (point-min))
                  (while (re-search-forward "^[[:space:]]*\\\\section{" nil t)
                    (setq count (1+ count)))
                  count))
              (let ((count 0))
                (save-excursion
                  (goto-char (point-min))
                  (while (re-search-forward "^[[:space:]]*\\\\subsection{" nil t)
                    (setq count (1+ count)))
                  count))))
   ```
3. If mode is nil, enable it: `M-x beamer-section-fold-mode`

### Toggle Not Working

**Problem**: `C-c s t` does not work on section or subsection headlines.

**Solutions**:
1. Ensure you have the latest version (2.0.2) of the package
2. The fixes for toggling are included in version 2.0.1 and later
3. Try positioning cursor at different points on the section/subsection line

### Subsections Not Folding Independently

**Problem**: Folding a subsection folds the entire section.

**Solutions**:
1. Ensure you are using subsection-specific commands: `C-c s s f`
2. The generic toggle `C-c s t` detects whether you are on a section or subsection line
3. Section folds inherently include all subsection content

### Sections Not Found

**Problem**: No sections are being detected.

**Solutions**:
1. Verify sections use a standard format: `\section{Title}` or `\section[Short]{Title}`
2. Note that starred sections (`\section*{}`) are not folded
3. Check for unusual whitespace

### Conflicts with Other Modes

**Problem**: Beamer Section Fold conflicts with another package.

**Solutions**:
1. Check for other folding modes (outline-mode, hs-minor-mode)
2. Try disabling other folding modes
3. Report the conflict as an issue on GitHub

## Contributing

Contributions are welcome! Here is how you can help:

### Reporting Bugs

Please include:
- Emacs version (`M-x emacs-version`)
- Steps to reproduce
- Expected vs. actual behavior
- Minimal example beamer document
- Whether the issue involves sections, subsections, or both

### Submitting Pull Requests

1. Fork the repository
2. Create a feature branch: `git checkout -b feature-name`
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass: `make test`
6. Commit: `git commit -am 'Add feature'`
7. Push: `git push origin feature-name`
8. Submit a pull request

### Development Setup

```bash
# Clone the repository
git clone https://github.com/MooersLab/beamer-section-fold.git
cd beamer-section-fold

# Build documentation
make info

# Run the tests and all other checks
make check

# Install locally for testing
make install-user
```

### Coding Guidelines

- Follow Emacs Lisp conventions
- Include docstrings for all functions
- Add tests for new features
- Use `lexical-binding: t`
- Keep lines under 80 characters when practical
- Use helper functions to avoid code duplication

## Related packages

These Emacs Lisp packages from [MooersLab](https://github.com/MooersLab) also make it easier to edit LaTeX in Emacs.

| Package | What it does |
|:--------|:-------------|
| [latex-fold-subsection-el](https://github.com/MooersLab/latex-fold-subsection-el) | Folds any LaTeX file to a chosen section depth, like a table of contents |
| [latex-index-pulldown-el](https://github.com/MooersLab/latex-index-pulldown-el) | Adds a table-of-contents pulldown menu for LaTeX documents |
| [latex-speed-commands-el](https://github.com/MooersLab/latex-speed-commands-el) | Brings the single-key speed commands of Org mode to LaTeX sectioning lines |
| [latex-structure](https://github.com/MooersLab/latex-structure) | Org-style structure editing for LaTeX buffers |
| [latex-tempo](https://github.com/MooersLab/latex-tempo) | Org-tempo style `<key TAB` templates for LaTeX buffers |
| [latex-babel-el](https://github.com/MooersLab/latex-babel-el) | Polyglot literate programming in LaTeX |
| [restore-latex-backslashes-el](https://github.com/MooersLab/restore-latex-backslashes-el) | Puts back the backslashes that other programs strip out of LaTeX source |
| [snippet-latex-mode](https://github.com/MooersLab/snippet-latex-mode) | Yasnippet snippets for `latex-mode` |

## Similar Projects

- **outline-mode**: Built-in Emacs mode for general outlining
- **outshine**: Enhanced outline-mode with org-mode-like features
- **latex-fold-mode**: Part of AUCTeX for folding LaTeX environments
- **origami.el**: Generic code folding for Emacs

## Acknowledgments

- Inspired by org-mode's folding capabilities
- Built with guidance from the Emacs community
- Tested extensively on real beamer presentations

## License

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with this program. If not, see <https://www.gnu.org/licenses/>.

| What | License | File |
|:-----|:--------|:-----|
| Source code | GNU General Public License, version 3 or later | [LICENSE](LICENSE) |
| Screenshots and animated GIFs | Creative Commons Attribution 4.0 International (CC BY 4.0) | [images/LICENSE](images/LICENSE) |
| Info manual | GNU Free Documentation License, version 1.3 or later | [doc/fdl-1.3.texi](doc/fdl-1.3.texi) |

## Contact

- **Author**: Blaine Mooers
- **Email**: blaine-mooers@ou.edu
- **Repository**: https://github.com/MooersLab/beamer-section-fold
- **Issues**: https://github.com/MooersLab/beamer-section-fold/issues

## Update history

| Version | Date | Type | Change |
|:--------|:-----|:-----|:-------|
| 2.0.2 | 2026-12-20 | Changed | Code refactored for readability and maintainability, with no change in behavior |
| 2.0.2 | 2026-12-20 | Enhanced | Test suite expanded to 112 tests |
| 2.0.2 | 2026-12-20 | Enhanced | Info manual rewritten with a node for every topic, three indices, and the text of its license |
| 2.0.2 | 2026-12-20 | New | `make` targets for linting, formatting, spell checking, link checking, and `make check` to run them all |
| 2.0.2 | 2026-12-20 | New | `LICENSE` file (GPL-3.0-or-later) for the code and `images/LICENSE` (CC BY 4.0) for the images |
| 2.0.2 | 2026-12-20 | New | Animated GIFs of navigation and of subsection folding |
| 2.0.2 | 2026-12-20 | New | Related packages section in the README |
| 2.0.2 | 2026-12-20 | Fixed | Removed the MELPA badge, which was a broken link because the package is not on MELPA yet |
| 2.0.1 | 2026-12-19 | Fixed | Fold indicators `[...]` and `[...subsection]` now appear at the end of folded headlines |
| 2.0.1 | 2026-12-19 | Fixed | Toggle acts on the section or subsection that holds point, and empty sections can be unfolded |
| 2.0.1 | 2026-12-19 | Fixed | Blank lines before headlines, a headline on the last line, and titles with braces are handled |
| 2.0.1 | 2026-12-19 | Fixed | A fold opened by isearch no longer leaves its indicator behind |
| 2.0.1 | 2026-12-19 | New | Headlines with an optional short title, such as `\section[Short]{Long}`, are recognized |
| 2.0.1 | 2026-12-19 | New | Screenshots and animated GIFs added to the README |
| 2.0.1 | 2026-12-19 | Changed | Requires Emacs 27.1 or later |
| 2.0.1 | 2026-12-19 | Changed | Contact address is now blaine-mooers@ou.edu |
| 2.0.1 | 2026-12-19 | Enhanced | Test suite expanded to 87 tests |
| 2.0 | 2024-12-21 | New | Subsection folding support with independent commands |
| 2.0 | 2024-12-21 | New | Hierarchical folding behavior (section folds include subsections) |
| 2.0 | 2024-12-21 | New | Separate visual indicators for sections `[...]` and subsections `[...subsection]` |
| 2.0 | 2024-12-21 | New | Subsection navigation commands (`C-c s s n`, `C-c s s p`) |
| 2.0 | 2024-12-21 | New | Subsection-specific fold/unfold commands |
| 2.0 | 2024-12-21 | New | `beamer-subsection-fold-face` for customizing subsection appearance |
| 2.0 | 2024-12-21 | Enhanced | Toggle function now intelligently detects section vs subsection |
| 2.0 | 2024-12-21 | Enhanced | Test suite expanded to 60+ tests with hierarchical folding coverage |
| 1.0 | 2024-12-20 | New | Initial release |
| 1.0 | 2024-12-20 | New | Section-based folding for beamer presentations |
| 1.0 | 2024-12-20 | New | Toggle, fold all, and unfold all functionality |
| 1.0 | 2024-12-20 | New | Navigation between sections |
| 1.0 | 2024-12-20 | New | Comprehensive test suite (40+ tests) |
| 1.0 | 2024-12-20 | New | Full documentation in Info format |
| 1.0 | 2024-12-20 | New | Isearch integration |

See [CHANGELOG.md](CHANGELOG.md) for the full details of each release.

---

**Happy folding!** 📊✨
