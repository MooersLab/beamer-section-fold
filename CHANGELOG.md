# Changelog

All notable changes to beamer-section-fold will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## Unreleased

### Planned
- MELPA package submission
- Support for custom fold indicators
- Configuration options for fold appearance
- Integration with org-beamer

## 2.0.2 - 2026-12-20

### Changed
- **Refactor for readability**: The three headline regexps are built by one helper, the fold type (`section` or `subsection`) selects the regexp and the fold bounds in one place, the fold indicator has its own function, and the unused title argument of the internal `beamer-section-fold--create-fold` is gone. Commands, key bindings, faces, messages, and behavior are unchanged.
- The file headers carry the GPL notice, the maintainer address, and an SPDX identifier.
- The Info manual was rewritten. Every topic has its own node, the commands and keys are indexed, and the manual includes the text of the GNU Free Documentation License that it already cited.
- The `Makefile` was reorganized. `make install-user` and the new `make uninstall-user` share the rules of the system-wide targets.

### Added
- 25 new tests, for 112 in total. They cover the regexp helpers, title parsing, fold bookkeeping, toggling inside hidden text, isearch, echo-area messages, buffer-local folds, the key map, and the list of commands.
- `make compile`, `make lint`, `make format`, `make format-check`, `make spell`, `make linkcheck`, and `make check`, with helper scripts in `scripts/`.
- `LICENSE` (GPL-3.0-or-later) for the code and `images/LICENSE` (CC BY 4.0) for the screenshots and animations.
- `images/navigate.gif` and `images/subsections.gif`.
- A "Related packages" section in the README with links to other MooersLab packages for LaTeX in Emacs.

### Fixed
- Removed the MELPA badge from the README. The package is not on MELPA yet, so the badge was a broken link.
- Removed the version-comparison links at the end of this file. They pointed at release tags that do not exist in the repository.

## 2.0.1 - 2026-12-19

### Added
- **Optional short titles**: Headlines of the form `\section[Short]{Long}` and `\subsection[Short]{Long}` are now recognized for folding, toggling, and navigation. Messages show the long title.

### Fixed
- **Fold indicators now appear**: The `[...]` and `[...subsection]` markers were deleted by Emacs as soon as they were created because they sat on empty overlays. Each marker now covers its headline line.
- **Empty sections can be unfolded**: Toggling an empty section or subsection a second time now removes its fold.
- **Toggle picks the right headline**: With point in body text, toggle now acts on the section or subsection that holds point. It used to fold the nearest subsection above, even one in an earlier section.
- **Toggle at the end of the buffer**: Toggling at the end of a folded last section now unfolds it.
- **No duplicate folds**: Folding a headline that is already folded no longer stacks a second fold on it.
- **Blank lines are not headlines**: Headline patterns now allow only spaces and tabs before `\section` and `\subsection`. In some major modes a blank line before a headline was treated as the headline.
- **Headline on the last line**: A headline that ends the buffer with no final newline no longer signals `End of buffer`.
- **Titles with braces**: Titles such as `\section{Results for \textbf{RNA}}` are now read in full in messages.
- **Isearch reveal removes the indicator**: When an incremental search ends inside a fold, the whole fold is removed. The `[...]` marker used to stay on the headline of the opened section.
- **Stale overlays are forgotten**: Overlays that Emacs deleted after an edit are dropped from the internal list.

### Changed
- Folded text is hidden without the `...` ellipsis at the start of the next line. The marker at the end of the headline is the fold indicator.
- The minimum Emacs version is now 27.1 because the faces use the `:extend` attribute.
- Added the `beamer-section-fold` customization group, which the faces already named.
- Corrected the package URL in the file header.
- Internal refactor for maintainability with no change to commands or key bindings.
- Test suite expanded from 60 to 87 tests.
- Added screenshots and animations to the README, in the `images` folder.
- The contact address is now blaine-mooers@ou.edu.

## 2.0.0 - 2024-12-21

### Added
- **Subsection folding support**: Independent folding of `\subsection{}` content
- **Hierarchical folding**: Section folds include all subsections within them
- **New subsection commands**:
  - `beamer-section-fold-subsection-fold-all` (C-c s s f) - Fold all subsections
  - `beamer-section-fold-subsection-unfold-all` (C-c s s u) - Unfold all subsections
  - `beamer-section-fold-next-subsection` (C-c s s n) - Navigate to next subsection
  - `beamer-section-fold-previous-subsection` (C-c s s p) - Navigate to previous subsection
- **New face**: `beamer-subsection-fold-face` for customizing subsection fold indicators
- **New visual indicator**: Subsections show `[...subsection]` when folded (distinct from sections)
- **New internal functions**:
  - `beamer-section-fold--find-subsection-bounds` - Find bounds of subsection at point
  - `beamer-section-fold-subsection-at-point` - Fold subsection at point
  - `beamer-section-fold--is-section-or-subsection-p` - Detect line type
  - `beamer-section-fold--find-fold-at-line` - Find fold ID at current line
  - `beamer-section-fold--delete-fold-by-id` - Delete fold by unique ID
  - `beamer-section-fold--generate-fold-id` - Generate unique fold IDs
- **Fold ID system**: Unique IDs for tracking related overlays (content + marker)
- **Test fixtures**: New `beamer-section-fold-test--hierarchical-buffer` for testing nested structures
- **Test helpers**:
  - `beamer-section-fold-test--count-overlays-by-type` - Count folds by type
  - `beamer-section-fold-test--subsection-folded-p` - Check if subsection is folded
  - `beamer-section-fold-test--goto-subsection` - Navigate to named subsection in tests

### Changed
- **Enhanced toggle behavior**: `beamer-section-fold-toggle-at-point` now intelligently detects whether cursor is on a section or subsection line and toggles the appropriate fold
- **Overlay management**: Overlays now store `beamer-fold-type` property ('section or 'subsection)
- **Marker overlays**: Now include fold type for proper identification
- **Clear function**: Updated to reset ID counter when clearing all folds
- **Version number**: Bumped to 2.0 to reflect significant new functionality

### Enhanced
- **Test suite**: Expanded from 40+ tests to 60+ tests including:
  - Subsection boundary detection tests
  - Subsection folding/unfolding tests
  - Hierarchical folding integration tests
  - Mixed section/subsection operation tests
  - Subsection navigation tests
  - Toggle behavior tests for both types
  - Edge cases for empty subsections
  - Performance tests with large hierarchical documents
- **Documentation**: Updated Texinfo manual with new chapter on hierarchical folding
- **README**: Comprehensive updates with subsection usage examples

### Fixed
- Toggle function now correctly identifies folds when cursor is positioned anywhere on section/subsection headlines
- Improved overlay cleanup when toggling folds

### Documentation
- Updated GNU Info manual to version 2.0
- New "Hierarchical Folding" chapter in documentation
- Updated command reference tables
- New usage scenarios for working with subsections
- Updated troubleshooting section

## 1.0.0 - 2024-12-20

### Added
- Initial release of beamer-section-fold
- Section-based folding for beamer presentations
- `beamer-section-fold-all` command to fold all sections
- `beamer-section-fold-unfold-all` command to unfold all sections
- `beamer-section-fold-toggle-at-point` command to toggle individual sections
- `beamer-section-fold-next-section` navigation command
- `beamer-section-fold-previous-section` navigation command
- Visual indicators for folded sections
- Integration with isearch (automatic fold reveal on search)
- Automatic mode activation for beamer documents via `beamer-section-fold-setup`
- Comprehensive test suite with 40+ tests using ERT
- Full documentation in GNU Info format
- README.md with tutorials and usage examples
- Makefile for building and installing documentation
- Support for both `latex-mode` and AUCTeX's `LaTeX-mode`

### Fixed
- Toggle function now correctly detects folds when cursor is on section headline
- Improved overlay management to prevent memory leaks
- Better handling of edge cases (empty sections, special characters in titles)

### Documentation
- Complete GNU Info manual (beamer-section-fold.info)
- Comprehensive README.md with installation and usage tutorials
- CONTRIBUTING.md with development guidelines
- Full API documentation via docstrings

### Testing
- Unit tests for core functionality
- Integration tests for complex scenarios
- Edge case tests
- Performance tests for large documents
- Continuous integration ready

## Version History

### Pre-release Development
- 2024-12-19: Initial implementation of folding mechanism
- 2024-12-19: Added toggle functionality
- 2024-12-19: Implemented navigation commands
- 2024-12-19: Created test suite
- 2024-12-20: Fixed toggle-at-point bug
- 2024-12-20: Added comprehensive documentation
- 2024-12-20: Prepared for public release (v1.0)
- 2024-12-21: Added subsection support (v2.0)
- 2024-12-21: Expanded test suite for hierarchical folding
- 2024-12-21: Updated all documentation for v2.0

---

## Release Notes

### Version 2.0.0 Notes

This major release introduces comprehensive subsection folding support, transforming
beamer-section-fold into a full hierarchical folding solution for Beamer presentations.

**Key Features:**
- Independent subsection folding
- Hierarchical document structure support
- Distinct visual indicators for sections and subsections
- Complete navigation between both sections and subsections
- Significantly expanded test coverage

**Known Limitations:**
- Starred sections and subsections (`\section*{}`, `\subsection*{}`) are not folded
- Requires standard section/subsection formatting
- Does not support `\subsubsection{}` (may be added in future)

**Upgrade Notes:**
- Version 2.0 is fully backward compatible with version 1.0
- All existing keybindings continue to work
- New subsection commands use `C-c s s` prefix
- No configuration changes required

**Migration Guide:**
- Existing users: Simply update the .el file
- New features are opt-in (use subsection commands when needed)
- Existing workflows continue to work unchanged

### Version 1.0.0 Notes

This was the first public release of Beamer Section Fold. The package provided
stable section-based folding for daily use.

**Key Features:**
- Clean, minimal interface
- Reliable folding mechanism using overlays
- Comprehensive test coverage
- Full documentation

**Known Limitations:**
- Only works with `\section{}` level (subsection support added in 2.0)
- Starred sections (`\section*{}`) are not folded (by design)
- Requires standard section formatting

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for information about contributing to this project.

## Support

- Report bugs: https://github.com/MooersLab/beamer-section-fold/issues
- Ask questions: Open an issue with the `question` label
- Email: blaine-mooers@ou.edu
