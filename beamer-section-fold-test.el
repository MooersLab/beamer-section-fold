;;; beamer-section-fold-test.el --- Tests for beamer-section-fold -*- lexical-binding: t; -*-

;; Copyright (C) 2024-2026 Blaine Mooers

;; Author: Blaine Mooers <blaine-mooers@ou.edu>
;; URL: https://github.com/MooersLab/beamer-section-fold
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is not part of GNU Emacs.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Unit and integration tests for beamer-section-fold.el using ERT.
;; The tests cover section folding, subsection folding, hierarchical
;; folding, navigation, isearch, messages, and the public interface.
;;
;; Run them with "make test" or with M-x beamer-section-fold-test-run-all.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'beamer-section-fold)

;;; Test Fixtures and Helpers

(defvar beamer-section-fold-test--sample-buffer-1
  "\\documentclass{beamer}

\\section{Introduction}
\\begin{frame}
\\frametitle{First Frame}
Content here
\\end{frame}
\\note{
Some notes
}

\\section{Methods}
\\begin{frame}
\\frametitle{Second Frame}
More content
\\end{frame}

\\section{Results}
\\begin{frame}
\\frametitle{Third Frame}
Results here
\\end{frame}
"
  "Sample beamer document with multiple sections.")

(defvar beamer-section-fold-test--sample-buffer-2
  "\\documentclass{beamer}

\\section{Only Section}
\\begin{frame}
\\frametitle{Only Frame}
Content
\\end{frame}
"
  "Sample beamer document with single section.")

(defvar beamer-section-fold-test--hierarchical-buffer
  "\\documentclass{beamer}

\\section{Introduction}
\\begin{frame}
\\frametitle{Welcome}
Introduction content
\\end{frame}

\\subsection{Background}
\\begin{frame}
\\frametitle{Historical Context}
Background information
\\end{frame}

\\subsection{Motivation}
\\begin{frame}
\\frametitle{Why This Matters}
Motivation details
\\end{frame}

\\section{Methods}
\\subsection{Data Collection}
\\begin{frame}
\\frametitle{Collection Process}
Data collection details
\\end{frame}

\\subsection{Analysis}
\\begin{frame}
\\frametitle{Analytical Approach}
Analysis methodology
\\end{frame}

\\section{Results}
\\begin{frame}
\\frametitle{Findings}
Results without subsections
\\end{frame}
"
  "Sample beamer document with sections and subsections.")

(defvar beamer-section-fold-test--empty-buffer
  "\\documentclass{beamer}

Some content without sections.
"
  "Sample beamer document without sections.")

(defvar beamer-section-fold-test--whitespace-variations
  "\\documentclass{beamer}

  \\section{Indented Section}
\\begin{frame}
Content
\\end{frame}

\\section{Normal Section}
\\begin{frame}
Content
\\end{frame}
"
  "Sample beamer document with whitespace variations.")

(defmacro beamer-section-fold-test-with-buffer (content &rest body)
  "Execute BODY in a temporary LaTeX buffer with CONTENT."
  (declare (indent 1))
  `(with-temp-buffer
     (latex-mode)
     (insert ,content)
     (goto-char (point-min))
     (beamer-section-fold-mode 1)
     ,@body))

(defun beamer-section-fold-test--count-overlays ()
  "Count the number of beamer-section-fold overlays in the buffer."
  (length beamer-section-fold-overlays))

(defun beamer-section-fold-test--count-invisible-overlays ()
  "Count the number of invisible fold overlays in the buffer."
  (cl-count-if (lambda (ov)
                 (and (overlay-get ov 'beamer-section-fold)
                      (overlay-get ov 'invisible)))
               beamer-section-fold-overlays))

(defun beamer-section-fold-test--count-marker-overlays ()
  "Count the number of marker overlays (the visible [...] indicators)."
  (cl-count-if (lambda (ov)
                 (overlay-get ov 'beamer-section-fold-marker))
               beamer-section-fold-overlays))

(defun beamer-section-fold-test--count-overlays-by-type (fold-type)
  "Count the number of overlays with FOLD-TYPE (section or subsection)."
  (cl-count-if (lambda (ov)
                 (and (overlay-get ov 'beamer-section-fold)
                      (overlay-get ov 'invisible)
                      (eq (overlay-get ov 'beamer-fold-type) fold-type)))
               beamer-section-fold-overlays))

(defun beamer-section-fold-test--section-folded-p (&optional pos)
  "Return t if the section at POS (or point) is folded.
Checks both at point and just after the section line."
  (setq pos (or pos (point)))
  (save-excursion
    (goto-char pos)
    (let ((overlays (overlays-at pos))
          (folded nil))
      ;; Check at point
      (dolist (ov overlays)
        (when (overlay-get ov 'beamer-section-fold)
          (setq folded t)))
      ;; If not found and we are on a section line, check after it
      (unless folded
        (beginning-of-line)
        (when (looking-at "^[[:space:]]*\\\\section{")
          (end-of-line)
          (forward-char 1)
          (let ((overlays-here (overlays-at (point))))
            (dolist (ov overlays-here)
              (when (overlay-get ov 'beamer-section-fold)
                (setq folded t))))))
      folded)))

(defun beamer-section-fold-test--subsection-folded-p (&optional pos)
  "Return t if the subsection at POS (or point) is folded."
  (setq pos (or pos (point)))
  (save-excursion
    (goto-char pos)
    (let ((overlays (overlays-at pos))
          (folded nil))
      ;; Check at point
      (dolist (ov overlays)
        (when (and (overlay-get ov 'beamer-section-fold)
                   (eq (overlay-get ov 'beamer-fold-type) 'subsection))
          (setq folded t)))
      ;; If not found and we are on a subsection line, check after it
      (unless folded
        (beginning-of-line)
        (when (looking-at "^[[:space:]]*\\\\subsection{")
          (end-of-line)
          (forward-char 1)
          (let ((overlays-here (overlays-at (point))))
            (dolist (ov overlays-here)
              (when (and (overlay-get ov 'beamer-section-fold)
                         (eq (overlay-get ov 'beamer-fold-type) 'subsection))
                (setq folded t))))))
      folded)))

(defun beamer-section-fold-test--goto-section (section-name)
  "Move point to the line containing SECTION-NAME."
  (goto-char (point-min))
  (re-search-forward (concat "\\\\section{" (regexp-quote section-name) "}"))
  (beginning-of-line))

(defun beamer-section-fold-test--goto-subsection (subsection-name)
  "Move point to the line containing SUBSECTION-NAME."
  (goto-char (point-min))
  (re-search-forward (concat "\\\\subsection{" (regexp-quote subsection-name) "}"))
  (beginning-of-line))

;;; Unit Tests - Finding Section Bounds

(ert-deftest beamer-section-fold-test-find-section-bounds-valid ()
  "Test finding section bounds for a valid section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (let ((bounds (beamer-section-fold--find-section-bounds)))
      (should bounds)
      (should (= 3 (length bounds)))
      (should (stringp (nth 2 bounds)))
      (should (string= "Introduction" (nth 2 bounds)))
      (should (< (nth 0 bounds) (nth 1 bounds))))))

(ert-deftest beamer-section-fold-test-find-section-bounds-not-on-section ()
  "Test finding section bounds when not on a section line."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (goto-char (point-min))
    (re-search-forward "\\\\begin{frame}")
    (let ((bounds (beamer-section-fold--find-section-bounds)))
      (should-not bounds))))

(ert-deftest beamer-section-fold-test-find-section-bounds-last-section ()
  "Test finding section bounds for the last section in buffer."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Results")
    (let ((bounds (beamer-section-fold--find-section-bounds)))
      (should bounds)
      (should (string= "Results" (nth 2 bounds)))
      ;; End should be point-max because there is no next section
      (should (= (nth 1 bounds) (point-max))))))

(ert-deftest beamer-section-fold-test-find-section-bounds-with-whitespace ()
  "Test finding section bounds with indented section command."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--whitespace-variations
    (beamer-section-fold-test--goto-section "Indented Section")
    (let ((bounds (beamer-section-fold--find-section-bounds)))
      (should bounds)
      (should (string= "Indented Section" (nth 2 bounds))))))

;;; Unit Tests - Finding Subsection Bounds

(ert-deftest beamer-section-fold-test-find-subsection-bounds-valid ()
  "Test finding subsection bounds for a valid subsection."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    (let ((bounds (beamer-section-fold--find-subsection-bounds)))
      (should bounds)
      (should (= 3 (length bounds)))
      (should (stringp (nth 2 bounds)))
      (should (string= "Background" (nth 2 bounds)))
      (should (< (nth 0 bounds) (nth 1 bounds))))))

(ert-deftest beamer-section-fold-test-find-subsection-bounds-not-on-subsection ()
  "Test finding subsection bounds when not on a subsection line."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (goto-char (point-min))
    (re-search-forward "\\\\begin{frame}")
    (let ((bounds (beamer-section-fold--find-subsection-bounds)))
      (should-not bounds))))

(ert-deftest beamer-section-fold-test-find-subsection-bounds-last-in-section ()
  "Test finding bounds for last subsection in a section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Motivation")
    (let ((bounds (beamer-section-fold--find-subsection-bounds)))
      (should bounds)
      (should (string= "Motivation" (nth 2 bounds)))
      ;; Should end before next section
      (should (< (nth 1 bounds) (point-max))))))

;;; Unit Tests - Creating Folds

(ert-deftest beamer-section-fold-test-create-fold-basic ()
  "Test creating a basic fold overlay."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold--create-fold 100 200 'section)
      (should (> (beamer-section-fold-test--count-overlays) overlay-count-before)))))

(ert-deftest beamer-section-fold-test-create-fold-subsection ()
  "Test creating a subsection fold overlay."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold--create-fold 100 200 'subsection)
      (should (> (beamer-section-fold-test--count-overlays) overlay-count-before))
      ;; Verify it is marked as subsection type
      (let ((found-subsection-overlay nil))
        (dolist (ov beamer-section-fold-overlays)
          (when (eq (overlay-get ov 'beamer-fold-type) 'subsection)
            (setq found-subsection-overlay t)))
        (should found-subsection-overlay)))))

(ert-deftest beamer-section-fold-test-create-fold-zero-length ()
  "Test that creating a zero-length fold creates only a marker overlay.
This supports empty sections where the next section immediately follows."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold--create-fold 100 100 'section)
      ;; Should create exactly 1 overlay (marker only, no content)
      (should (= (beamer-section-fold-test--count-overlays) (1+ overlay-count-before))))))

(ert-deftest beamer-section-fold-test-create-fold-invalid-range ()
  "Test that creating fold with end < start does not create overlay."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold--create-fold 200 100 'section)
      (should (= (beamer-section-fold-test--count-overlays) overlay-count-before)))))

;;; Unit Tests - Folding Single Section

(ert-deftest beamer-section-fold-test-fold-section-at-point-valid ()
  "Test folding a section when point is on section line."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold-section-at-point)
      (should (> (beamer-section-fold-test--count-overlays) overlay-count-before)))))

(ert-deftest beamer-section-fold-test-fold-section-at-point-not-on-section ()
  "Test folding when point is not on a section line should do nothing."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (goto-char (point-min))
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold-section-at-point)
      (should (= (beamer-section-fold-test--count-overlays) overlay-count-before)))))

;;; Unit Tests - Folding Single Subsection

(ert-deftest beamer-section-fold-test-fold-subsection-at-point-valid ()
  "Test folding a subsection when point is on subsection line."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold-subsection-at-point)
      (should (> (beamer-section-fold-test--count-overlays) overlay-count-before))
      (should (beamer-section-fold-test--subsection-folded-p)))))

(ert-deftest beamer-section-fold-test-fold-subsection-at-point-not-on-subsection ()
  "Test folding when point is not on a subsection line should do nothing."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (goto-char (point-min))
    (let ((overlay-count-before (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold-subsection-at-point)
      (should (= (beamer-section-fold-test--count-overlays) overlay-count-before)))))

;;; Unit Tests - Folding All Sections

(ert-deftest beamer-section-fold-test-fold-all-multiple-sections ()
  "Test folding all sections in a buffer with multiple sections."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    ;; Should have created overlays (2 per section: one for content, one for marker)
    (should (> (beamer-section-fold-test--count-overlays) 0))
    ;; Count sections
    (let ((section-count 0))
      (goto-char (point-min))
      (while (re-search-forward "^[[:space:]]*\\\\section{" nil t)
        (setq section-count (1+ section-count)))
      ;; Should have invisible overlays equal to section count
      (should (= (beamer-section-fold-test--count-invisible-overlays) section-count)))))

(ert-deftest beamer-section-fold-test-fold-all-single-section ()
  "Test folding all sections in a buffer with a single section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-2
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 1))))

(ert-deftest beamer-section-fold-test-fold-all-no-sections ()
  "Test folding all when there are no sections."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--empty-buffer
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-fold-all-clears-existing ()
  "Test that folding all clears existing folds first."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (let ((count-after-first (beamer-section-fold-test--count-overlays)))
      (beamer-section-fold-all)
      (let ((count-after-second (beamer-section-fold-test--count-overlays)))
        ;; Should have same count, not doubled
        (should (= count-after-first count-after-second))))))

;;; Unit Tests - Folding All Subsections

(ert-deftest beamer-section-fold-test-fold-all-subsections ()
  "Test folding all subsections in a buffer."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-subsection-fold-all)
    ;; Count subsections
    (let ((subsection-count 0))
      (goto-char (point-min))
      (while (re-search-forward "^[[:space:]]*\\\\subsection{" nil t)
        (setq subsection-count (1+ subsection-count)))
      ;; Should have folded all subsections
      (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection)
                 subsection-count)))))

(ert-deftest beamer-section-fold-test-fold-subsections-preserves-section-folds ()
  "Test that folding subsections does not affect section folds."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    ;; First fold all sections
    (beamer-section-fold-all)
    (let ((section-fold-count (beamer-section-fold-test--count-overlays-by-type 'section)))
      ;; Now fold all subsections
      (beamer-section-fold-subsection-fold-all)
      ;; Section folds should still be there
      (should (= (beamer-section-fold-test--count-overlays-by-type 'section)
                 section-fold-count)))))

;;; Unit Tests - Unfolding

(ert-deftest beamer-section-fold-test-unfold-all ()
  "Test unfolding all sections."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (should (> (beamer-section-fold-test--count-overlays) 0))
    (beamer-section-fold-unfold-all)
    (should (= (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-unfold-all-subsections ()
  "Test unfolding all subsections while preserving section folds."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    ;; Fold both sections and subsections
    (beamer-section-fold-all)
    (beamer-section-fold-subsection-fold-all)
    (let ((section-fold-count (beamer-section-fold-test--count-overlays-by-type 'section)))
      ;; Unfold only subsections
      (beamer-section-fold-subsection-unfold-all)
      ;; Subsections should be unfolded
      (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection) 0))
      ;; Sections should still be folded
      (should (= (beamer-section-fold-test--count-overlays-by-type 'section)
                 section-fold-count)))))

(ert-deftest beamer-section-fold-test-clear-all-when-no-folds ()
  "Test clearing all when there are no folds should not error."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (should (= (beamer-section-fold-test--count-overlays) 0))
    (beamer-section-fold--clear-all)
    (should (= (beamer-section-fold-test--count-overlays) 0))))

;;; Unit Tests - Toggle (Updated for sections and subsections)

(ert-deftest beamer-section-fold-test-toggle-fold-on-section-line ()
  "Test toggling fold when cursor is on section headline."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    ;; Initially not folded
    (should-not (beamer-section-fold-test--section-folded-p))
    (should (= (beamer-section-fold-test--count-overlays) 0))
    ;; Toggle to fold
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--section-folded-p))
    (should (> (beamer-section-fold-test--count-overlays) 0))
    ;; Toggle to unfold
    (beamer-section-fold-toggle-at-point)
    (should-not (beamer-section-fold-test--section-folded-p))
    (should (= (beamer-section-fold-test--count-invisible-overlays) 0))))

(ert-deftest beamer-section-fold-test-toggle-fold-on-subsection-line ()
  "Test toggling fold when cursor is on subsection headline."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    ;; Initially not folded
    (should-not (beamer-section-fold-test--subsection-folded-p))
    ;; Toggle to fold
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--subsection-folded-p))
    (should (> (beamer-section-fold-test--count-overlays) 0))
    ;; Toggle to unfold
    (beamer-section-fold-toggle-at-point)
    (should-not (beamer-section-fold-test--subsection-folded-p))
    (should (= (beamer-section-fold-test--count-invisible-overlays) 0))))

(ert-deftest beamer-section-fold-test-toggle-section-with-subsections ()
  "Test that toggling a section folds all subsections within it."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-section "Introduction")
    ;; Fold the section
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--section-folded-p))
    ;; Try to find subsection (should be hidden)
    (goto-char (point-min))
    (let ((found-background (re-search-forward "\\\\subsection{Background}" nil t)))
      ;; Subsection exists but should be in folded region
      (should found-background))))

(ert-deftest beamer-section-fold-test-toggle-rapid-sequence ()
  "Test rapid toggling works correctly."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Methods")
    ;; Toggle 10 times rapidly
    (dotimes (i 10)
      (beamer-section-fold-toggle-at-point)
      ;; Check state is correct
      (if (cl-evenp i)
          ;; After even number of toggles (1, 3, 5...) should be folded
          (should (beamer-section-fold-test--section-folded-p))
        ;; After odd number of toggles (2, 4, 6...) should be unfolded
        (should-not (beamer-section-fold-test--section-folded-p))))))

(ert-deftest beamer-section-fold-test-toggle-all-sections-individually ()
  "Test toggling each section individually."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    ;; Fold each section
    (dolist (section '("Introduction" "Methods" "Results"))
      (beamer-section-fold-test--goto-section section)
      (beamer-section-fold-toggle-at-point)
      (should (beamer-section-fold-test--section-folded-p)))

    ;; All should be folded
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))

    ;; Unfold each section
    (dolist (section '("Introduction" "Methods" "Results"))
      (beamer-section-fold-test--goto-section section)
      (beamer-section-fold-toggle-at-point)
      (should-not (beamer-section-fold-test--section-folded-p)))

    ;; All should be unfolded (no invisible/content folds remain)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 0))))

;;; Unit Tests - Navigation

(ert-deftest beamer-section-fold-test-next-section ()
  "Test moving to next section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-next-section)
    (should (looking-at ".*\\\\section{Methods}"))))

(ert-deftest beamer-section-fold-test-next-section-at-last ()
  "Test moving to next section when at last section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Results")
    (let ((pos-before (point)))
      (beamer-section-fold-next-section)
      ;; Should stay at same position
      (should (= pos-before (point))))))

(ert-deftest beamer-section-fold-test-previous-section ()
  "Test moving to previous section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Methods")
    (beamer-section-fold-previous-section)
    (should (looking-at ".*\\\\section{Introduction}"))))

(ert-deftest beamer-section-fold-test-previous-section-at-first ()
  "Test moving to previous section when at first section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (let ((pos-before (point)))
      (beamer-section-fold-previous-section)
      ;; Should stay at same position
      (should (= pos-before (point))))))

(ert-deftest beamer-section-fold-test-next-subsection ()
  "Test moving to next subsection."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    (beamer-section-fold-next-subsection)
    (should (looking-at ".*\\\\subsection{Motivation}"))))

(ert-deftest beamer-section-fold-test-next-subsection-at-last ()
  "Test moving to next subsection when at last subsection."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Analysis")
    (let ((pos-before (point)))
      (beamer-section-fold-next-subsection)
      ;; Should stay at same position
      (should (= pos-before (point))))))

(ert-deftest beamer-section-fold-test-previous-subsection ()
  "Test moving to previous subsection."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Motivation")
    (beamer-section-fold-previous-subsection)
    (should (looking-at ".*\\\\subsection{Background}"))))

(ert-deftest beamer-section-fold-test-previous-subsection-at-first ()
  "Test moving to previous subsection when at first subsection."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    (let ((pos-before (point)))
      (beamer-section-fold-previous-subsection)
      ;; Should stay at same position
      (should (= pos-before (point))))))

;;; Integration Tests - Hierarchical Folding

(ert-deftest beamer-section-fold-test-hierarchical-section-folds-subsections ()
  "Test that folding a section hides subsections within it."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    ;; Fold the Introduction section
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    ;; Subsections should be hidden by section fold
    (should (beamer-section-fold-test--section-folded-p))
    ;; Count should be for section only
    (should (= (beamer-section-fold-test--count-overlays-by-type 'section) 1))))

(ert-deftest beamer-section-fold-test-subsection-fold-independent ()
  "Test that subsection folds work independently when section is unfolded."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    ;; Fold individual subsections
    (beamer-section-fold-test--goto-subsection "Background")
    (beamer-section-fold-subsection-at-point)
    (beamer-section-fold-test--goto-subsection "Data Collection")
    (beamer-section-fold-subsection-at-point)
    ;; Should have 2 subsection folds
    (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection) 2))
    ;; No section folds
    (should (= (beamer-section-fold-test--count-overlays-by-type 'section) 0))))

(ert-deftest beamer-section-fold-test-mixed-section-subsection-folding ()
  "Test mixing section and subsection folding operations."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    ;; Fold one section
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    ;; Fold subsections in another section
    (beamer-section-fold-test--goto-subsection "Data Collection")
    (beamer-section-fold-subsection-at-point)
    (beamer-section-fold-test--goto-subsection "Analysis")
    (beamer-section-fold-subsection-at-point)
    ;; Should have both types of folds
    (should (= (beamer-section-fold-test--count-overlays-by-type 'section) 1))
    (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection) 2))))

;;; Integration Tests - Mode Activation

(ert-deftest beamer-section-fold-test-mode-activation ()
  "Test that mode can be activated and deactivated."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (should beamer-section-fold-mode)
    (beamer-section-fold-mode -1)
    (should-not beamer-section-fold-mode)))

(ert-deftest beamer-section-fold-test-mode-deactivation-clears-folds ()
  "Test that deactivating mode clears all folds."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (should (> (beamer-section-fold-test--count-overlays) 0))
    (beamer-section-fold-mode -1)
    (should (= (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-mode-lighter ()
  "Test that mode lighter is set correctly."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (should (member '(beamer-section-fold-mode " BmrFold") minor-mode-alist))))

;;; Integration Tests - Complex Scenarios

(ert-deftest beamer-section-fold-test-fold-unfold-sequence ()
  "Test a sequence of fold and unfold operations."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    ;; Fold all
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))
    ;; Unfold all
    (beamer-section-fold-unfold-all)
    (should (= (beamer-section-fold-test--count-overlays) 0))
    ;; Fold single section
    (beamer-section-fold-test--goto-section "Methods")
    (beamer-section-fold-section-at-point)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 1))
    ;; Fold all again
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))))

(ert-deftest beamer-section-fold-test-selective-folding ()
  "Test folding only some sections."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    ;; Fold first section
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    ;; Fold third section
    (beamer-section-fold-test--goto-section "Results")
    (beamer-section-fold-section-at-point)
    ;; Should have 2 invisible overlays
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))))

(ert-deftest beamer-section-fold-test-navigation-while-folded ()
  "Test navigation between sections while some are folded."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    ;; Navigate from first to last
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-next-section)
    (should (looking-at ".*\\\\section{Methods}"))
    (beamer-section-fold-next-section)
    (should (looking-at ".*\\\\section{Results}"))
    ;; Navigate back
    (beamer-section-fold-previous-section)
    (should (looking-at ".*\\\\section{Methods}"))))

(ert-deftest beamer-section-fold-test-mixed-fold-unfold-operations ()
  "Test mixing fold-all and individual toggle operations."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    ;; Fold all
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))
    ;; Unfold one section with toggle
    (beamer-section-fold-test--goto-section "Methods")
    (beamer-section-fold-toggle-at-point)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))
    ;; Fold it again
    (beamer-section-fold-toggle-at-point)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))))

;;; Integration Tests - Edge Cases

(ert-deftest beamer-section-fold-test-empty-section ()
  "Test folding an empty section (section with no content)."
  (beamer-section-fold-test-with-buffer
      "\\documentclass{beamer}

\\section{Empty Section}
\\section{Next Section}
\\begin{frame}
Content
\\end{frame}
"
    (beamer-section-fold-test--goto-section "Empty Section")
    (beamer-section-fold-section-at-point)
    ;; Should still create a fold even if content is minimal
    (should (> (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-empty-subsection ()
  "Test folding an empty subsection."
  (beamer-section-fold-test-with-buffer
      "\\documentclass{beamer}

\\section{Section}
\\subsection{Empty}
\\subsection{Next}
\\begin{frame}
Content
\\end{frame}
"
    (beamer-section-fold-test--goto-subsection "Empty")
    (beamer-section-fold-subsection-at-point)
    (should (> (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-section-at-buffer-start ()
  "Test folding when section is at the very start of buffer."
  (beamer-section-fold-test-with-buffer
      "\\section{First}
\\begin{frame}
Content
\\end{frame}

\\section{Second}
\\begin{frame}
Content
\\end{frame}
"
    (goto-char (point-min))
    (beamer-section-fold-section-at-point)
    (should (> (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-special-characters-in-title ()
  "Test folding sections with special characters in title."
  (beamer-section-fold-test-with-buffer
      "\\documentclass{beamer}

\\section{Title with $\\alpha$ and \\textbf{bold}}
\\begin{frame}
Content
\\end{frame}

\\section{Another Section}
\\begin{frame}
Content
\\end{frame}
"
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))))

(ert-deftest beamer-section-fold-test-nested-environments ()
  "Test folding sections with deeply nested environments."
  (beamer-section-fold-test-with-buffer
      "\\documentclass{beamer}

\\section{Nested}
\\begin{frame}
\\begin{itemize}
  \\item Item 1
  \\begin{enumerate}
    \\item Subitem 1
    \\item Subitem 2
  \\end{enumerate}
\\end{itemize}
\\end{frame}

\\section{Next}
Content
"
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))))

(ert-deftest beamer-section-fold-test-section-starred ()
  "Test that starred sections (\\section*) are not folded."
  (beamer-section-fold-test-with-buffer
      "\\documentclass{beamer}

\\section{Normal}
Content

\\section*{Starred}
Content

\\section{Another Normal}
Content
"
    (beamer-section-fold-all)
    ;; Should only fold 2 sections (the non-starred ones)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))))

;;; Integration Tests - Buffer Modification

(ert-deftest beamer-section-fold-test-edit-while-folded ()
  "Test that editing is possible in folded sections."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    ;; Try to find and edit content in folded section
    (goto-char (point-min))
    (re-search-forward "First Frame")
    ;; Should be able to insert text
    (insert " EDITED")
    (should (save-excursion
              (goto-char (point-min))
              (search-forward "First Frame EDITED" nil t)))))

(ert-deftest beamer-section-fold-test-delete-section-while-folded ()
  "Test deleting content while folded."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    ;; Delete the Methods section
    (beamer-section-fold-test--goto-section "Methods")
    (let ((start (point)))
      (beamer-section-fold-test--goto-section "Results")
      (delete-region start (point)))
    ;; Should still have folds for remaining sections
    (should (> (beamer-section-fold-test--count-overlays) 0))))

;;; Integration Tests - Setup Function

(ert-deftest beamer-section-fold-test-setup-detects-beamer ()
  "Test that setup function detects beamer documents."
  (with-temp-buffer
    (latex-mode)
    (insert beamer-section-fold-test--sample-buffer-1)
    (goto-char (point-min))
    (beamer-section-fold-setup)
    (should beamer-section-fold-mode)))

(ert-deftest beamer-section-fold-test-setup-ignores-non-beamer ()
  "Test that setup function ignores non-beamer documents."
  (with-temp-buffer
    (latex-mode)
    (insert "\\documentclass{article}\n\\begin{document}\nContent\n\\end{document}")
    (goto-char (point-min))
    (beamer-section-fold-setup)
    (should-not beamer-section-fold-mode)))

;;; Performance Tests

(ert-deftest beamer-section-fold-test-large-document ()
  "Test folding a document with many sections."
  (with-temp-buffer
    (latex-mode)
    (insert "\\documentclass{beamer}\n\n")
    ;; Create 50 sections
    (dotimes (i 50)
      (insert (format "\\section{Section %d}\n" i))
      (insert "\\begin{frame}\n")
      (insert (format "\\frametitle{Frame %d}\n" i))
      (insert "Content here\n")
      (insert "\\end{frame}\n\n"))
    (goto-char (point-min))
    (beamer-section-fold-mode 1)
    ;; Test that folding all works
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 50))
    ;; Test that unfolding all works
    (beamer-section-fold-unfold-all)
    (should (= (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-large-document-with-subsections ()
  "Test folding a document with many sections and subsections."
  (with-temp-buffer
    (latex-mode)
    (insert "\\documentclass{beamer}\n\n")
    ;; Create 20 sections with 3 subsections each
    (dotimes (i 20)
      (insert (format "\\section{Section %d}\n" i))
      (dotimes (j 3)
        (insert (format "\\subsection{Subsection %d.%d}\n" i j))
        (insert "\\begin{frame}\n")
        (insert "Content\n")
        (insert "\\end{frame}\n\n")))
    (goto-char (point-min))
    (beamer-section-fold-mode 1)
    ;; Test folding all subsections
    (beamer-section-fold-subsection-fold-all)
    (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection) 60))
    ;; Test folding all sections
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-overlays-by-type 'section) 20))))

(ert-deftest beamer-section-fold-test-toggle-stress-test ()
  "Stress test toggle function with rapid operations on multiple sections."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    ;; Toggle each section multiple times
    (dotimes (_ 5)
      (dolist (section '("Introduction" "Methods" "Results"))
        (beamer-section-fold-test--goto-section section)
        (beamer-section-fold-toggle-at-point)))
    ;; After odd number of cycles, all should be folded
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))))

;;; Regression Tests - Version 2.0.1 Bug Fixes

(defun beamer-section-fold-test--live-markers ()
  "Return the marker overlays that are still alive in the buffer."
  (let ((markers nil))
    (dolist (ov beamer-section-fold-overlays (nreverse markers))
      (when (and (overlay-buffer ov)
                 (overlay-get ov 'beamer-section-fold-marker))
        (push ov markers)))))

(defun beamer-section-fold-test--hidden-p (text)
  "Return non-nil when the first occurrence of TEXT is inside a fold."
  (save-excursion
    (goto-char (point-min))
    (search-forward text)
    (eq (get-char-property (match-beginning 0) 'invisible)
        'beamer-section-fold)))

(ert-deftest beamer-section-fold-test-indicator-survives-folding ()
  "Test that the fold indicator stays alive on the headline line."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    (let ((markers (beamer-section-fold-test--live-markers)))
      (should (= (length markers) 1))
      (should (string= (overlay-get (car markers) 'after-string) " [...]"))
      ;; The indicator is drawn at the end of the headline line
      (should (= (overlay-end (car markers)) (line-end-position)))
      (should (= (overlay-start (car markers)) (line-beginning-position))))))

(ert-deftest beamer-section-fold-test-subsection-indicator-text ()
  "Test that a folded subsection shows its own indicator text."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-subsection "Background")
    (beamer-section-fold-subsection-at-point)
    (let ((markers (beamer-section-fold-test--live-markers)))
      (should (= (length markers) 1))
      (should (string= (overlay-get (car markers) 'after-string)
                       " [...subsection]")))))

(ert-deftest beamer-section-fold-test-fold-all-shows-every-indicator ()
  "Test that folding all sections leaves one live indicator per section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (should (= (length (beamer-section-fold-test--live-markers)) 3))))

(ert-deftest beamer-section-fold-test-indicator-stays-at-line-end-when-typing ()
  "Test that text typed at the end of a folded headline precedes the indicator."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    (end-of-line)
    (insert " % note")
    (let ((marker (car (beamer-section-fold-test--live-markers))))
      (should (= (overlay-end marker) (line-end-position))))))

(ert-deftest beamer-section-fold-test-toggle-empty-section-twice ()
  "Test that an empty section can be folded and then unfolded by toggling."
  (beamer-section-fold-test-with-buffer
      "\\section{Empty Section}
\\section{Next Section}
Content
"
    (beamer-section-fold-test--goto-section "Empty Section")
    (beamer-section-fold-toggle-at-point)
    (should (= (length (beamer-section-fold-test--live-markers)) 1))
    (beamer-section-fold-toggle-at-point)
    (should (= (length (beamer-section-fold-test--live-markers)) 0))
    (should (= (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-toggle-in-body-folds-enclosing-section ()
  "Test that toggling in section text does not fold an earlier subsection."
  (beamer-section-fold-test-with-buffer
      "\\section{One}
\\subsection{Inner}
Inner text
\\section{Two}
Body of two
"
    (goto-char (point-min))
    (search-forward "Body of two")
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--hidden-p "Body of two"))
    (should-not (beamer-section-fold-test--hidden-p "Inner text"))
    (should (= (beamer-section-fold-test--count-overlays-by-type 'section) 1))
    (should (= (beamer-section-fold-test--count-overlays-by-type 'subsection) 0))))

(ert-deftest beamer-section-fold-test-toggle-in-body-folds-enclosing-subsection ()
  "Test that toggling in subsection text folds that subsection only."
  (beamer-section-fold-test-with-buffer
      "\\section{One}
Intro text
\\subsection{Inner}
Inner text
\\section{Two}
Body of two
"
    (goto-char (point-min))
    (search-forward "Inner text")
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--hidden-p "Inner text"))
    (should-not (beamer-section-fold-test--hidden-p "Intro text"))
    (should-not (beamer-section-fold-test--hidden-p "Body of two"))))

(ert-deftest beamer-section-fold-test-toggle-in-section-intro-folds-section ()
  "Test that toggling in text before the first subsection folds the section."
  (beamer-section-fold-test-with-buffer
      "\\section{One}
Intro text
\\subsection{Inner}
Inner text
\\section{Two}
Body of two
"
    (goto-char (point-min))
    (search-forward "Intro text")
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--hidden-p "Intro text"))
    (should (beamer-section-fold-test--hidden-p "Inner text"))
    (should-not (beamer-section-fold-test--hidden-p "Body of two"))))

(ert-deftest beamer-section-fold-test-folding-twice-makes-one-fold ()
  "Test that folding a headline that is already folded adds no second fold."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Introduction")
    (beamer-section-fold-section-at-point)
    (beamer-section-fold-section-at-point)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 1))
    (beamer-section-fold-toggle-at-point)
    (should (= (beamer-section-fold-test--count-overlays) 0))))

(ert-deftest beamer-section-fold-test-toggle-at-buffer-end-unfolds ()
  "Test that toggling at the end of the buffer unfolds a folded last section."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (goto-char (point-max))
    (beamer-section-fold-toggle-at-point)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))
    (should-not (beamer-section-fold-test--hidden-p "Results here"))))

(ert-deftest beamer-section-fold-test-blank-line-is-not-a-headline ()
  "Test that a blank line before a headline is not taken for the headline.
The major mode matters because a newline has whitespace syntax in
some modes."
  (dolist (mode '(fundamental-mode text-mode latex-mode))
    (with-temp-buffer
      (funcall mode)
      (insert "\\section{A}\nx\n\n  \n\\section{B}\ny\n")
      (goto-char (point-min))
      (forward-line 2)
      (should-not (beamer-section-fold--is-section-or-subsection-p))
      (should-not (beamer-section-fold--find-section-bounds))
      (forward-line 1)
      (should-not (beamer-section-fold--is-section-or-subsection-p))
      (forward-line 1)
      (should (eq (beamer-section-fold--is-section-or-subsection-p) 'section)))))

(ert-deftest beamer-section-fold-test-headline-on-last-line-without-newline ()
  "Test folding when the last headline ends the buffer with no newline."
  (beamer-section-fold-test-with-buffer
      "\\section{First}
Content
\\section{Last}"
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 1))
    (should (= (length (beamer-section-fold-test--live-markers)) 2))
    (goto-char (point-max))
    (should (equal (beamer-section-fold--find-section-bounds)
                   (list (point-max) (point-max) "Last")))
    ;; The indicator of the last fold sits on the last line
    (should (cl-some (lambda (ov) (= (overlay-end ov) (point-max)))
                     (beamer-section-fold-test--live-markers)))))

(ert-deftest beamer-section-fold-test-subsection-on-last-line-without-newline ()
  "Test folding all subsections when the last one ends the buffer."
  (beamer-section-fold-test-with-buffer
      "\\section{First}
\\subsection{A}
Content
\\subsection{B}"
    (beamer-section-fold-subsection-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 1))
    (should (= (length (beamer-section-fold-test--live-markers)) 2))))

(ert-deftest beamer-section-fold-test-title-with-nested-braces ()
  "Test that a title holding braces of its own is read in full."
  (beamer-section-fold-test-with-buffer
      "\\section{Title with $\\alpha$ and \\textbf{bold}}
Content
\\subsection{A {B} C}
More
\\section{Escaped \\} brace}
End
"
    (should (string= (nth 2 (beamer-section-fold--find-section-bounds))
                     "Title with $\\alpha$ and \\textbf{bold}"))
    (beamer-section-fold-test--goto-subsection "A {B} C")
    (should (string= (nth 2 (beamer-section-fold--find-subsection-bounds))
                     "A {B} C"))
    (goto-char (point-min))
    (search-forward "Escaped")
    (should (string= (nth 2 (beamer-section-fold--find-section-bounds))
                     "Escaped \\} brace"))))

(ert-deftest beamer-section-fold-test-title-with-unbalanced-braces ()
  "Test that an unbalanced title still folds and ends at the first brace."
  (beamer-section-fold-test-with-buffer
      "\\section{Open {brace}
Content
\\section{No closing brace
More
"
    (should (string= (nth 2 (beamer-section-fold--find-section-bounds))
                     "Open {brace"))
    (forward-line 2)
    (should-not (beamer-section-fold--find-section-bounds))))

(ert-deftest beamer-section-fold-test-invisibility-spec ()
  "Test that the mode hides folds without an ellipsis and cleans up after."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (should (memq 'beamer-section-fold buffer-invisibility-spec))
    (should-not (member '(beamer-section-fold . t) buffer-invisibility-spec))
    (beamer-section-fold-mode -1)
    (should-not (memq 'beamer-section-fold buffer-invisibility-spec))))

(ert-deftest beamer-section-fold-test-dead-overlays-are-forgotten ()
  "Test that overlays removed by an edit do not pile up in the overlay list."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    ;; Deleting the Methods section and its headline kills both overlays
    (beamer-section-fold-test--goto-section "Methods")
    (let ((start (point)))
      (beamer-section-fold-test--goto-section "Results")
      (delete-region start (point)))
    (beamer-section-fold-subsection-unfold-all)
    (should (cl-every #'overlay-buffer beamer-section-fold-overlays))
    (should (= (length (beamer-section-fold-test--live-markers)) 2))))

(ert-deftest beamer-section-fold-test-customization-group ()
  "Test that the faces belong to a defined customization group."
  (should (get 'beamer-section-fold 'group-documentation))
  (should (facep 'beamer-section-fold-face))
  (should (facep 'beamer-subsection-fold-face)))

(defvar beamer-section-fold-test--short-title-buffer
  "\\documentclass{beamer}
\\section[Intro]{Introduction to the Problem}
Intro text
\\subsection[Hist]{A Long Historical Background}
History text
\\subsection{Plain Subsection}
Plain text
\\section{Plain Section}
Plain section text
\\section[Res]{Results with \\textbf{bold} text}
Results text
"
  "Sample beamer document with optional short titles.")

(ert-deftest beamer-section-fold-test-short-title-section-bounds ()
  "Test that \\section[Short]{Long} is a headline whose title is the long one."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--short-title-buffer
    (forward-line 1)
    (should (eq (beamer-section-fold--is-section-or-subsection-p) 'section))
    (let ((bounds (beamer-section-fold--find-section-bounds)))
      (should bounds)
      (should (string= (nth 2 bounds) "Introduction to the Problem"))
      ;; The fold ends at the next section, which has no short title
      (should (save-excursion
                (goto-char (nth 1 bounds))
                (looking-at "\\\\section{Plain Section}"))))))

(ert-deftest beamer-section-fold-test-short-title-subsection-bounds ()
  "Test that \\subsection[Short]{Long} is a headline with the long title."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--short-title-buffer
    (forward-line 3)
    (should (eq (beamer-section-fold--is-section-or-subsection-p) 'subsection))
    (let ((bounds (beamer-section-fold--find-subsection-bounds)))
      (should (string= (nth 2 bounds) "A Long Historical Background"))
      (should (save-excursion
                (goto-char (nth 1 bounds))
                (looking-at "\\\\subsection{Plain Subsection}"))))))

(ert-deftest beamer-section-fold-test-short-title-ends-earlier-folds ()
  "Test that a headline with a short title ends the fold before it."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--short-title-buffer
    (beamer-section-fold-test--goto-section "Plain Section")
    (let ((bounds (beamer-section-fold--find-section-bounds)))
      (should (save-excursion
                (goto-char (nth 1 bounds))
                (looking-at "\\\\section\\[Res\\]"))))
    ;; A subsection fold stops at a subsection that has a short title
    (goto-char (point-min))
    (insert "\\subsection{Before}\nx\n\\subsection[S]{After}\ny\n")
    (goto-char (point-min))
    (let ((bounds (beamer-section-fold--find-subsection-bounds)))
      (should (save-excursion
                (goto-char (nth 1 bounds))
                (looking-at "\\\\subsection\\[S\\]"))))))

(ert-deftest beamer-section-fold-test-short-title-fold-all ()
  "Test that folding all sections and subsections counts short-title headlines."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--short-title-buffer
    (beamer-section-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 3))
    (should (beamer-section-fold-test--hidden-p "Intro text"))
    (should (beamer-section-fold-test--hidden-p "Results text"))
    (beamer-section-fold-unfold-all)
    (beamer-section-fold-subsection-fold-all)
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))
    (should (beamer-section-fold-test--hidden-p "History text"))
    (should-not (beamer-section-fold-test--hidden-p "Intro text"))))

(ert-deftest beamer-section-fold-test-short-title-toggle ()
  "Test toggling on a short-title headline and in the text below it."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--short-title-buffer
    (forward-line 1)
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--hidden-p "Intro text"))
    (beamer-section-fold-toggle-at-point)
    (should (= (beamer-section-fold-test--count-overlays) 0))
    (search-forward "History text")
    (beamer-section-fold-toggle-at-point)
    (should (beamer-section-fold-test--hidden-p "History text"))
    (should-not (beamer-section-fold-test--hidden-p "Intro text"))
    (should-not (beamer-section-fold-test--hidden-p "Plain text"))))

(ert-deftest beamer-section-fold-test-short-title-navigation ()
  "Test that navigation stops at headlines with short titles."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--short-title-buffer
    (beamer-section-fold-next-section)
    (should (looking-at "\\\\section\\[Intro\\]"))
    (beamer-section-fold-next-subsection)
    (should (looking-at "\\\\subsection\\[Hist\\]"))
    (goto-char (point-max))
    (beamer-section-fold-previous-section)
    (should (looking-at "\\\\section\\[Res\\]"))
    (should (string= (nth 2 (beamer-section-fold--find-section-bounds))
                     "Results with \\textbf{bold} text"))))

(ert-deftest beamer-section-fold-test-short-title-rejects-other-forms ()
  "Test that starred and malformed short-title headlines are not headlines."
  (dolist (line '("\\section*[Short]{Long}"
                  "\\section*{Starred}"
                  "\\section[Unclosed{Long}"
                  "\\section [Short]{Long}"
                  "\\sectionfoo[Short]{Long}"))
    (with-temp-buffer
      (insert line "\nText\n")
      (goto-char (point-min))
      (should-not (beamer-section-fold--is-section-or-subsection-p))
      (should-not (beamer-section-fold--find-section-bounds)))))

(ert-deftest beamer-section-fold-test-short-title-empty-brackets ()
  "Test that an empty short title is accepted."
  (beamer-section-fold-test-with-buffer "\\section[]{Not in the Outline}\nText\n"
    (should (string= (nth 2 (beamer-section-fold--find-section-bounds))
                     "Not in the Outline"))))

(ert-deftest beamer-section-fold-test-isearch-show-removes-whole-fold ()
  "Test that opening a fold from isearch removes its indicator too."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (beamer-section-fold-test--goto-section "Methods")
    (let ((content-ov nil))
      (dolist (ov (overlays-at (line-beginning-position 2)))
        (when (overlay-get ov 'beamer-section-fold)
          (setq content-ov ov)))
      (should content-ov)
      (should (eq (overlay-get content-ov 'isearch-open-invisible)
                  'beamer-section-fold--isearch-show))
      (beamer-section-fold--isearch-show content-ov))
    (should-not (beamer-section-fold-test--hidden-p "More content"))
    (should (= (beamer-section-fold-test--count-invisible-overlays) 2))
    (should (= (length (beamer-section-fold-test--live-markers)) 2))))

;;; Unit Tests - Headline Regexps

(ert-deftest beamer-section-fold-test-headline-regexp-builder ()
  "Test that the regexp builder anchors, escapes, and opens the title."
  (let ((regexp (beamer-section-fold--headline-regexp "section")))
    (should (string-match-p regexp "\\section{A}"))
    (should (string-match-p regexp "  \t\\section[S]{A}"))
    (should-not (string-match-p regexp "\\subsection{A}"))
    (should-not (string-match-p regexp "text \\section{A}"))
    (should-not (string-match-p regexp "section{A}"))))

(ert-deftest beamer-section-fold-test-regexp-for-fold-type ()
  "Test that each fold type maps to its own headline regexp."
  (should (eq (beamer-section-fold--regexp-for 'section)
              beamer-section-fold--section-regexp))
  (should (eq (beamer-section-fold--regexp-for 'subsection)
              beamer-section-fold--subsection-regexp)))

(ert-deftest beamer-section-fold-test-any-headline-regexp ()
  "Test that the combined regexp matches both kinds and nothing deeper."
  (let ((regexp beamer-section-fold--any-headline-regexp))
    (should (string-match-p regexp "\\section{A}"))
    (should (string-match-p regexp "\\subsection{A}"))
    (should-not (string-match-p regexp "\\subsubsection{A}"))
    (should-not (string-match-p regexp "\\sectionmark{A}"))))

(ert-deftest beamer-section-fold-test-commented-headline-is-ignored ()
  "Test that a commented-out headline is not folded."
  (beamer-section-fold-test-with-buffer
      "% \\section{Old}\nold text\n\\section{New}\nnew text\n"
    (beamer-section-fold-all)
    (should (= (length (beamer-section-fold-test--live-markers)) 1))
    (should-not (beamer-section-fold-test--hidden-p "old text"))
    (should (beamer-section-fold-test--hidden-p "new text"))))

;;; Unit Tests - Headline Kind, Title, and Line

(ert-deftest beamer-section-fold-test-headline-kind ()
  "Test the kind reported for section, subsection, and body lines."
  (beamer-section-fold-test-with-buffer
      beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-test--goto-section "Introduction")
    (should (eq (beamer-section-fold--is-section-or-subsection-p) 'section))
    (search-forward "\\subsection{Background}")
    (should (eq (beamer-section-fold--is-section-or-subsection-p)
                'subsection))
    (forward-line 1)
    (should-not (beamer-section-fold--is-section-or-subsection-p))))

(ert-deftest beamer-section-fold-test-headline-kind-keeps-point ()
  "Test that asking for the headline kind does not move point."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Methods")
    (end-of-line)
    (let ((before (point)))
      (beamer-section-fold--is-section-or-subsection-p)
      (should (= (point) before)))))

(ert-deftest beamer-section-fold-test-title-from ()
  "Test title extraction for plain, escaped, and unclosed titles."
  (with-temp-buffer
    (insert "\\section{Plain}\n"
            "\\section{50\\% \\{done\\}}\n"
            "\\section{No closing brace\n")
    (goto-char (point-min))
    (dolist (expected '("Plain" "50\\% \\{done\\}" nil))
      (should (looking-at beamer-section-fold--section-regexp))
      (should (equal (beamer-section-fold--title-from (match-end 0))
                     expected))
      (forward-line 1))))

(ert-deftest beamer-section-fold-test-unclosed-title-is-not-folded ()
  "Test that a headline with no closing brace on its line is left alone."
  (beamer-section-fold-test-with-buffer "\\section{Broken\ntext\n"
    (should-not (beamer-section-fold--find-section-bounds))
    (beamer-section-fold-all)
    (should-not beamer-section-fold-overlays)))

(ert-deftest beamer-section-fold-test-headline-line-before ()
  "Test that the headline line is the line before the fold start."
  (with-temp-buffer
    (insert "\\section{One}\nbody\n")
    (goto-char (point-min))
    (let ((line-end (line-end-position)))
      (forward-line 1)
      (should (equal (beamer-section-fold--headline-line-before (point))
                     (cons (point-min) line-end))))))

;;; Unit Tests - Fold Bookkeeping

(ert-deftest beamer-section-fold-test-fold-ids-are-unique ()
  "Test that every fold gets its own ID and its overlays share it."
  (beamer-section-fold-test-with-buffer
      beamer-section-fold-test--hierarchical-buffer
    (beamer-section-fold-all)
    (beamer-section-fold-subsection-fold-all)
    (let ((marker-ids (mapcar (lambda (ov) (overlay-get ov 'beamer-fold-id))
                              (beamer-section-fold-test--live-markers))))
      (should (= (length marker-ids)
                 (length (delete-dups (copy-sequence marker-ids)))))
      (dolist (ov beamer-section-fold-overlays)
        (should (memq (overlay-get ov 'beamer-fold-id) marker-ids))))))

(ert-deftest beamer-section-fold-test-marker-and-content-are-linked ()
  "Test that the two overlays of a fold point at each other."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-2
    (beamer-section-fold-test--goto-section "Only Section")
    (let* ((content-ov (progn (beamer-section-fold-section-at-point)
                              (car (overlays-at (line-beginning-position 2)))))
           (marker-ov (overlay-get content-ov 'beamer-marker-overlay)))
      (should (overlay-get marker-ov 'beamer-section-fold-marker))
      (should (eq (overlay-get marker-ov 'beamer-content-overlay) content-ov))
      (should (eq (overlay-get marker-ov 'beamer-fold-id)
                  (overlay-get content-ov 'beamer-fold-id))))))

(ert-deftest beamer-section-fold-test-clear-all-resets-id-counter ()
  "Test that unfolding everything restarts the fold ID counter."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (should (> beamer-section-fold--id-counter 0))
    (beamer-section-fold-unfold-all)
    (should (= beamer-section-fold--id-counter 0))
    (should-not beamer-section-fold-overlays)))

(ert-deftest beamer-section-fold-test-indicator-faces ()
  "Test that each indicator carries the face of its fold type."
  (should (eq (get-text-property 1 'face
                                 (beamer-section-fold--indicator 'section))
              'beamer-section-fold-face))
  (should (eq (get-text-property 1 'face
                                 (beamer-section-fold--indicator 'subsection))
              'beamer-subsection-fold-face)))

(ert-deftest beamer-section-fold-test-folds-are-buffer-local ()
  "Test that folding one buffer leaves another buffer alone."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (let ((first (current-buffer)))
      (beamer-section-fold-all)
      (beamer-section-fold-test-with-buffer
          beamer-section-fold-test--sample-buffer-2
        (should-not beamer-section-fold-overlays)
        (beamer-section-fold-all)
        (beamer-section-fold-unfold-all))
      (with-current-buffer first
        (should (= (length (beamer-section-fold-test--live-markers)) 3))))))

(ert-deftest beamer-section-fold-test-folding-does-not-change-text ()
  "Test that folding and unfolding never modify the buffer text."
  (beamer-section-fold-test-with-buffer
      beamer-section-fold-test--hierarchical-buffer
    (set-buffer-modified-p nil)
    (beamer-section-fold-all)
    (beamer-section-fold-subsection-fold-all)
    (beamer-section-fold-toggle-at-point)
    (beamer-section-fold-unfold-all)
    (should-not (buffer-modified-p))
    (should (string= (buffer-string)
                     beamer-section-fold-test--hierarchical-buffer))))

;;; Unit Tests - Isearch

(ert-deftest beamer-section-fold-test-isearch-temporary-open ()
  "Test that isearch can reveal and hide a fold without removing it."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-2
    (beamer-section-fold-all)
    (let* ((content-ov (car (cl-remove-if-not
                             (lambda (ov) (overlay-get ov 'beamer-section-fold))
                             beamer-section-fold-overlays)))
           (reveal (overlay-get content-ov 'isearch-open-invisible-temporary)))
      (funcall reveal content-ov nil)
      (should-not (overlay-get content-ov 'invisible))
      (funcall reveal content-ov t)
      (should (eq (overlay-get content-ov 'invisible) 'beamer-section-fold))
      (should (overlay-buffer content-ov)))))

;;; Unit Tests - Toggle Inside Hidden Text

(ert-deftest beamer-section-fold-test-toggle-inside-hidden-text-unfolds ()
  "Test that a toggle with point in hidden text removes that fold only."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-all)
    (goto-char (point-min))
    (search-forward "More content")
    (should (beamer-section-fold-test--hidden-p "More content"))
    (beamer-section-fold-toggle-at-point)
    (should-not (beamer-section-fold-test--hidden-p "More content"))
    (should (beamer-section-fold-test--hidden-p "Content here"))
    (should (= (length (beamer-section-fold-test--live-markers)) 2))))

;;; Unit Tests - Messages

(defmacro beamer-section-fold-test--last-message (&rest body)
  "Run BODY and return the last text passed to `message'."
  (declare (indent 0))
  `(let ((last nil))
     (cl-letf (((symbol-function 'message)
                (lambda (format-string &rest args)
                  (setq last (apply #'format format-string args)))))
       ,@body)
     last))

(ert-deftest beamer-section-fold-test-fold-all-message-counts ()
  "Test the count and the plural in the fold-all messages."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-all))
                     "Folded 3 sections")))
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-2
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-all))
                     "Folded 1 section"))
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-subsection-fold-all))
                     "Folded 0 subsections"))))

(ert-deftest beamer-section-fold-test-navigation-messages ()
  "Test the message shown when there is no headline to move to."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--empty-buffer
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-next-section))
                     "No next section found"))
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-previous-subsection))
                     "No previous subsection found"))))

(ert-deftest beamer-section-fold-test-toggle-messages ()
  "Test the messages shown when a toggle folds and then unfolds."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (beamer-section-fold-test--goto-section "Methods")
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-toggle-at-point))
                     "Folded section: Methods"))
    (should (string= (beamer-section-fold-test--last-message
                       (beamer-section-fold-toggle-at-point))
                     "Section unfolded"))))

;;; Unit Tests - Public Interface

(ert-deftest beamer-section-fold-test-commands-are-interactive ()
  "Test that every documented command exists and is interactive."
  (dolist (command '(beamer-section-fold-mode
                     beamer-section-fold-all
                     beamer-section-fold-unfold-all
                     beamer-section-fold-section-at-point
                     beamer-section-fold-toggle-at-point
                     beamer-section-fold-next-section
                     beamer-section-fold-previous-section
                     beamer-section-fold-subsection-at-point
                     beamer-section-fold-subsection-fold-all
                     beamer-section-fold-subsection-unfold-all
                     beamer-section-fold-next-subsection
                     beamer-section-fold-previous-subsection))
    (should (commandp command))))

(ert-deftest beamer-section-fold-test-keymap-bindings ()
  "Test that every documented key is bound to its command."
  (pcase-dolist (`(,key . ,command)
                 '(("C-c s f" . beamer-section-fold-all)
                   ("C-c s u" . beamer-section-fold-unfold-all)
                   ("C-c s t" . beamer-section-fold-toggle-at-point)
                   ("C-c s n" . beamer-section-fold-next-section)
                   ("C-c s p" . beamer-section-fold-previous-section)
                   ("C-c s s f" . beamer-section-fold-subsection-fold-all)
                   ("C-c s s u" . beamer-section-fold-subsection-unfold-all)
                   ("C-c s s t" . beamer-section-fold-toggle-at-point)
                   ("C-c s s n" . beamer-section-fold-next-subsection)
                   ("C-c s s p" . beamer-section-fold-previous-subsection)))
    (should (eq (lookup-key beamer-section-fold-mode-map (kbd key))
                command))))

(ert-deftest beamer-section-fold-test-mode-off-removes-invisibility-spec ()
  "Test that turning the mode off removes its invisibility spec."
  (beamer-section-fold-test-with-buffer beamer-section-fold-test--sample-buffer-1
    (should (invisible-p 'beamer-section-fold))
    (beamer-section-fold-mode -1)
    (should-not (and (listp buffer-invisibility-spec)
                     (memq 'beamer-section-fold buffer-invisibility-spec)))))

(ert-deftest beamer-section-fold-test-setup-ignores-other-modes ()
  "Test that setup does nothing outside LaTeX buffers."
  (with-temp-buffer
    (text-mode)
    (insert "\\documentclass{beamer}\n\\section{One}\n")
    (beamer-section-fold-setup)
    (should-not beamer-section-fold-mode)))

(ert-deftest beamer-section-fold-test-setup-accepts-class-options ()
  "Test that setup detects beamer when the class has options."
  (with-temp-buffer
    (latex-mode)
    (insert "\\documentclass[aspectratio=169,12pt]{beamer}\n")
    (beamer-section-fold-setup)
    (should beamer-section-fold-mode)))

;;; Test Runner

(defun beamer-section-fold-test-run-all ()
  "Run every test of beamer-section-fold."
  (interactive)
  (ert-run-tests-interactively "^beamer-section-fold-test-"))

(provide 'beamer-section-fold-test)

;;; beamer-section-fold-test.el ends here
