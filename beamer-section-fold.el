;;; beamer-section-fold.el --- Fold beamer frames by section and subsection -*- lexical-binding: t; -*-

;; Copyright (C) 2024 Blaine Mooers

;; Author: Blaine Mooers
;; Version: 2.0.1
;; Package-Requires: ((emacs "27.1"))
;; Keywords: tex, convenience
;; URL: https://github.com/MooersLab/beamer-section-fold

;;; Commentary:

;; This package provides folding capabilities for beamer presentations
;; based on \section{} and \subsection{} headlines.  Headlines with an
;; optional short title, such as \section[Short]{Long}, are recognized
;; too.  It folds all content
;; (frames and notes) between section and subsection headlines while keeping
;; the headlines visible.

;; Usage:
;;   M-x beamer-section-fold-mode to enable the minor mode
;;
;; Section commands:
;;   C-c s f - Fold all sections
;;   C-c s u - Unfold all sections
;;   C-c s t - Toggle fold at point (section or subsection)
;;   C-c s n - Next section
;;   C-c s p - Previous section
;;
;; Subsection commands:
;;   C-c s s f - Fold all subsections
;;   C-c s s u - Unfold all subsections
;;   C-c s s t - Toggle subsection at point
;;   C-c s s n - Next subsection
;;   C-c s s p - Previous subsection

;;; Code:

(defgroup beamer-section-fold nil
  "Fold beamer presentations by section and subsection."
  :group 'tex
  :prefix "beamer-section-fold-"
  :link '(url-link "https://github.com/MooersLab/beamer-section-fold"))

(defvar-local beamer-section-fold-overlays nil
  "List of overlays used for folding beamer sections and subsections.")

(defvar-local beamer-section-fold--id-counter 0
  "Counter for generating unique fold IDs.")

(defface beamer-section-fold-face
  '((t (:inherit region :extend t)))
  "Face for folded section indicator."
  :group 'beamer-section-fold)

(defface beamer-subsection-fold-face
  '((t (:inherit shadow :extend t)))
  "Face for folded subsection indicator."
  :group 'beamer-section-fold)

;;; Headline patterns

(defconst beamer-section-fold--short-title-regexp
  "\\(?:\\[[^]\n]*\\]\\)?"
  "Regexp matching the optional short title of a headline.
The short title is the bracketed argument in \\section[Short]{Long}.")

(defconst beamer-section-fold--section-regexp
  (concat "^[ \t]*\\\\section" beamer-section-fold--short-title-regexp "{")
  "Regexp matching the start of a \\section headline.
The match ends just after the brace that opens the title.")

(defconst beamer-section-fold--subsection-regexp
  (concat "^[ \t]*\\\\subsection" beamer-section-fold--short-title-regexp "{")
  "Regexp matching the start of a \\subsection headline.
The match ends just after the brace that opens the title.")

(defconst beamer-section-fold--any-headline-regexp
  (concat "^[ \t]*\\\\\\(?:sub\\)?section"
          beamer-section-fold--short-title-regexp "{")
  "Regexp matching the start of a \\section or \\subsection headline.
The match ends just after the brace that opens the title.")

;;; Overlay bookkeeping
;;
;; A fold is one or two overlays that share a numeric `beamer-fold-id':
;; a marker overlay that covers the headline line and shows the fold
;; indicator after it, plus a content overlay that hides the text when
;; there is text to hide.  Folds are looked up by ID and never by
;; position alone.
;;
;; The marker overlay must not be empty.  Emacs deletes an empty overlay
;; at once when it has the `evaporate' property.

(defun beamer-section-fold--generate-fold-id ()
  "Generate a unique fold ID."
  (setq beamer-section-fold--id-counter (1+ beamer-section-fold--id-counter)))

(defun beamer-section-fold--delete-overlays-with (property value)
  "Delete every live fold overlay whose PROPERTY is `equal' to VALUE.
Also forget overlays that Emacs has already deleted, for example
because the text they covered was removed."
  (dolist (ov (copy-sequence beamer-section-fold-overlays))
    (let ((live (overlay-buffer ov)))
      (when (or (not live)
                (equal (overlay-get ov property) value))
        (when live
          (delete-overlay ov))
        (setq beamer-section-fold-overlays
              (delq ov beamer-section-fold-overlays))))))

(defun beamer-section-fold--delete-fold-by-id (fold-id)
  "Delete all overlays with the given FOLD-ID."
  (beamer-section-fold--delete-overlays-with 'beamer-fold-id fold-id))

(defun beamer-section-fold--delete-subsection-folds ()
  "Delete all subsection folds and leave section folds alone."
  (beamer-section-fold--delete-overlays-with 'beamer-fold-type 'subsection))

(defun beamer-section-fold--clear-all ()
  "Remove all section and subsection fold overlays from the buffer."
  (interactive)
  (dolist (ov beamer-section-fold-overlays)
    (when (overlay-buffer ov)
      (delete-overlay ov)))
  (setq beamer-section-fold-overlays nil)
  (setq beamer-section-fold--id-counter 0)
  (message "All beamer sections and subsections unfolded"))

(defun beamer-section-fold--isearch-show (ov)
  "Unfold the fold that the content overlay OV belongs to.
Isearch calls this function when a search ends inside the fold.  The
whole fold is removed so that its indicator goes away with it."
  (beamer-section-fold--delete-fold-by-id (overlay-get ov 'beamer-fold-id)))

(defun beamer-section-fold--make-content-overlay (start end fold-type fold-id)
  "Hide the text from START to END and return the new overlay.
FOLD-TYPE is `section' or `subsection'.  FOLD-ID ties the overlay to
the marker overlay of the same fold."
  (let ((ov (make-overlay start end)))
    (overlay-put ov 'invisible 'beamer-section-fold)
    (overlay-put ov 'evaporate t)
    (overlay-put ov 'beamer-section-fold t)
    (overlay-put ov 'beamer-fold-type fold-type)
    (overlay-put ov 'beamer-fold-id fold-id)
    (overlay-put ov 'isearch-open-invisible 'beamer-section-fold--isearch-show)
    (overlay-put ov 'isearch-open-invisible-temporary
                 (lambda (ov hide)
                   (overlay-put ov 'invisible
                                (if hide 'beamer-section-fold nil))))
    ov))

(defun beamer-section-fold--make-marker-overlay (start end fold-type fold-id)
  "Show the fold indicator after the headline and return the new overlay.
START and END are the two ends of the headline line.  FOLD-TYPE is
`section' or `subsection'.  FOLD-ID ties the overlay to the content
overlay of the same fold."
  ;; The last argument makes text typed at the end of the headline join
  ;; the overlay, so the indicator stays at the end of the line.
  (let ((ov (make-overlay start end nil nil t))
        (indicator (if (eq fold-type 'subsection)
                       (propertize " [...subsection]"
                                   'face 'beamer-subsection-fold-face)
                     (propertize " [...]" 'face 'beamer-section-fold-face))))
    (overlay-put ov 'after-string indicator)
    (overlay-put ov 'beamer-section-fold-marker t)
    (overlay-put ov 'beamer-fold-type fold-type)
    (overlay-put ov 'beamer-fold-id fold-id)
    (overlay-put ov 'evaporate t)
    ov))

(defun beamer-section-fold--headline-line-before (fold-start)
  "Return (BEGINNING . END) of the headline line for a fold at FOLD-START.
The headline is the line before FOLD-START.  The one exception is a
headline on the last line of a buffer that has no final newline.
FOLD-START is then the end of the headline line itself."
  (save-excursion
    (goto-char fold-start)
    (unless (and (eobp) (not (bolp)))
      (forward-line -1))
    (cons (line-beginning-position) (line-end-position))))

(defun beamer-section-fold--create-fold (start end _title &optional is-subsection)
  "Create a fold overlay from START to END.
If IS-SUBSECTION is non-nil, use subsection styling.
_TITLE is ignored; it is kept so that existing callers still work.
For empty sections (where START equals END), only a marker overlay is created.
Return the content overlay, or nil when none was created."
  (when (>= end start)
    (let ((fold-type (if is-subsection 'subsection 'section))
          (fold-id (beamer-section-fold--generate-fold-id))
          (headline (beamer-section-fold--headline-line-before start))
          (content-ov nil)
          (marker-ov nil))
      (when (> end start)
        (setq content-ov (beamer-section-fold--make-content-overlay
                          start end fold-type fold-id))
        (push content-ov beamer-section-fold-overlays))
      (setq marker-ov (beamer-section-fold--make-marker-overlay
                       (car headline) (cdr headline) fold-type fold-id))
      (when content-ov
        (overlay-put marker-ov 'beamer-content-overlay content-ov)
        (overlay-put content-ov 'beamer-marker-overlay marker-ov))
      (push marker-ov beamer-section-fold-overlays)
      content-ov)))

;;; Finding headlines and their bounds

(defun beamer-section-fold--is-section-or-subsection-p ()
  "Return the kind of headline on the current line.
The value is the symbol `section', the symbol `subsection', or nil."
  (save-excursion
    (beginning-of-line)
    (cond
     ((looking-at beamer-section-fold--section-regexp) 'section)
     ((looking-at beamer-section-fold--subsection-regexp) 'subsection))))

(defun beamer-section-fold--title-from (title-start)
  "Return the headline title that begins at TITLE-START, or nil.
TITLE-START is the position just after the opening brace.  The title
ends at the matching closing brace on the same line, so a title may
hold braces of its own, as in \\textbf{bold}.  When the braces do not
balance on the line, the title ends at the first closing brace.
Return nil when the line has no closing brace."
  (save-excursion
    (goto-char title-start)
    (let ((line-end (line-end-position))
          (depth 1)
          (title-end nil))
      (while (and (not title-end) (< (point) line-end))
        (let ((char (char-after)))
          (cond
           ((eq char ?\\)               ; Skip an escaped character
            (forward-char 1))
           ((eq char ?{)
            (setq depth (1+ depth)))
           ((eq char ?})
            (setq depth (1- depth))
            (when (= depth 0)
              (setq title-end (point))))))
        (when (< (point) line-end)
          (forward-char 1)))
      (unless title-end
        (goto-char title-start)
        (when (search-forward "}" line-end t)
          (setq title-end (1- (point)))))
      (when title-end
        (buffer-substring-no-properties title-start title-end)))))

(defun beamer-section-fold--find-bounds (headline-regexp end-regexp)
  "Find the bounds of the headline at point.
HEADLINE-REGEXP matches the kind of headline wanted.  END-REGEXP
matches any headline that ends the fold.
Return (START END TITLE), or nil when the current line does not match."
  (save-excursion
    (beginning-of-line)
    (when (looking-at headline-regexp)
      (let ((title (beamer-section-fold--title-from (match-end 0)))
            fold-start)
        (when title
          ;; On a last line with no final newline this stops at the end
          ;; of the buffer, which gives an empty fold.
          (forward-line 1)
          (setq fold-start (point))
          (list fold-start
                (if (re-search-forward end-regexp nil t)
                    (line-beginning-position)
                  (point-max))
                title))))))

(defun beamer-section-fold--find-section-bounds ()
  "Find the bounds of the section at point.
Return (START END TITLE), or nil when point is not on a section line.
START is just after the section line, END is the start of the next
section line or the end of the buffer, and TITLE is the section title."
  (beamer-section-fold--find-bounds beamer-section-fold--section-regexp
                                    beamer-section-fold--section-regexp))

(defun beamer-section-fold--find-subsection-bounds ()
  "Find the bounds of the subsection at point.
Return (START END TITLE), or nil when point is not on a subsection line.
START is just after the subsection line, END is the start of the next
subsection or section line or the end of the buffer, and TITLE is the
subsection title."
  (beamer-section-fold--find-bounds beamer-section-fold--subsection-regexp
                                    beamer-section-fold--any-headline-regexp))

;;; Folding and unfolding

(defun beamer-section-fold--fold-at-point (fold-type)
  "Fold the headline of FOLD-TYPE at point.
FOLD-TYPE is `section' or `subsection'.
Do nothing when the headline is already folded.
Return non-nil when a fold was created."
  (let* ((is-subsection (eq fold-type 'subsection))
         (bounds (if is-subsection
                     (beamer-section-fold--find-subsection-bounds)
                   (beamer-section-fold--find-section-bounds))))
    (when (and bounds
               (not (beamer-section-fold--find-fold-at-line)))
      (let ((start (nth 0 bounds))
            (end (nth 1 bounds))
            (title (nth 2 bounds)))
        (beamer-section-fold--create-fold start end title is-subsection)
        (message "Folded %s: %s" fold-type title)))))

(defun beamer-section-fold--fold-every (fold-type headline-regexp)
  "Fold every headline of FOLD-TYPE in the buffer and report the count.
HEADLINE-REGEXP matches the headlines of that type."
  (save-excursion
    (goto-char (point-min))
    (let ((count 0))
      (while (re-search-forward headline-regexp nil t)
        (beginning-of-line)
        (when (beamer-section-fold--fold-at-point fold-type)
          (setq count (1+ count)))
        (forward-line 1))
      (message "Folded %d %s%s" count fold-type (if (= count 1) "" "s")))))

(defun beamer-section-fold-section-at-point ()
  "Fold the beamer section at point."
  (interactive)
  (beamer-section-fold--fold-at-point 'section))

(defun beamer-section-fold-all ()
  "Fold all beamer sections in the buffer."
  (interactive)
  (beamer-section-fold--clear-all)
  (beamer-section-fold--fold-every 'section
                                   beamer-section-fold--section-regexp))

(defun beamer-section-fold-unfold-all ()
  "Unfold all beamer sections in the buffer."
  (interactive)
  (beamer-section-fold--clear-all))

(defun beamer-section-fold-subsection-at-point ()
  "Fold the beamer subsection at point."
  (interactive)
  (beamer-section-fold--fold-at-point 'subsection))

(defun beamer-section-fold-subsection-fold-all ()
  "Fold all beamer subsections in the buffer."
  (interactive)
  (beamer-section-fold--delete-subsection-folds)
  (beamer-section-fold--fold-every 'subsection
                                   beamer-section-fold--subsection-regexp))

(defun beamer-section-fold-subsection-unfold-all ()
  "Unfold all beamer subsections in the buffer."
  (interactive)
  (beamer-section-fold--delete-subsection-folds)
  (message "All subsections unfolded"))

;;; Toggle (works for both sections and subsections)

(defun beamer-section-fold--content-overlay-at-point ()
  "Return the content overlay of the fold that hides point, or nil."
  (let ((found nil))
    (dolist (ov (overlays-at (point)) found)
      (when (and (overlay-get ov 'beamer-fold-id)
                 (not (overlay-get ov 'beamer-section-fold-marker)))
        (setq found ov)))))

(defun beamer-section-fold--find-fold-at-line ()
  "Find the fold ID of any fold at the current section/subsection line.
Return the fold ID if found, nil otherwise."
  (save-excursion
    (beginning-of-line)
    (when (beamer-section-fold--is-section-or-subsection-p)
      ;; Every fold has a marker overlay on its headline line, even an
      ;; empty fold that has no content overlay.
      (let ((fold-id nil))
        (dolist (ov (overlays-in (line-beginning-position) (line-end-position))
                    fold-id)
          (when (overlay-get ov 'beamer-section-fold-marker)
            (setq fold-id (overlay-get ov 'beamer-fold-id))))))))

(defun beamer-section-fold--goto-governing-headline ()
  "Move to the headline that governs point and return its type.
That is the headline on the current line, or else the nearest section
or subsection headline above point.  The type is `section' or
`subsection'.  Return nil and leave point at the beginning of the
line when no headline is found."
  (beginning-of-line)
  (when (or (beamer-section-fold--is-section-or-subsection-p)
            (re-search-backward beamer-section-fold--any-headline-regexp nil t))
    (beamer-section-fold--is-section-or-subsection-p)))

(defun beamer-section-fold--unfold (fold-id fold-type)
  "Delete the fold FOLD-ID and report that FOLD-TYPE was unfolded."
  (beamer-section-fold--delete-fold-by-id fold-id)
  (message "%s unfolded"
           (if (eq fold-type 'subsection) "Subsection" "Section")))

(defun beamer-section-fold-toggle-at-point ()
  "Toggle the fold of the beamer section or subsection at point.
Inside hidden text, unfold the fold that hides point.  Otherwise act
on the headline at point, or on the nearest headline above point."
  (interactive)
  (let ((content-ov (beamer-section-fold--content-overlay-at-point)))
    (if content-ov
        (beamer-section-fold--unfold
         (overlay-get content-ov 'beamer-fold-id)
         (overlay-get content-ov 'beamer-fold-type))
      (save-excursion
        (let* ((fold-type (beamer-section-fold--goto-governing-headline))
               (fold-id (and fold-type
                             (beamer-section-fold--find-fold-at-line))))
          (cond
           (fold-id (beamer-section-fold--unfold fold-id fold-type))
           (fold-type (beamer-section-fold--fold-at-point fold-type))))))))

;;; Navigation

(defun beamer-section-fold--goto-headline (headline-regexp backward description)
  "Move to the next headline matching HEADLINE-REGEXP.
Search backward for the previous headline when BACKWARD is non-nil.
When there is none, stay put and say that no DESCRIPTION was found."
  (let ((original-pos (point)))
    (if backward (beginning-of-line) (end-of-line))
    (if (if backward
            (re-search-backward headline-regexp nil t)
          (re-search-forward headline-regexp nil t))
        (beginning-of-line)
      (goto-char original-pos)
      (message "No %s found" description))))

(defun beamer-section-fold-next-section ()
  "Move to the next section headline.
If already at the last section, stay at current position."
  (interactive)
  (beamer-section-fold--goto-headline beamer-section-fold--section-regexp
                                      nil "next section"))

(defun beamer-section-fold-previous-section ()
  "Move to the previous section headline.
If already at the first section, stay at current position."
  (interactive)
  (beamer-section-fold--goto-headline beamer-section-fold--section-regexp
                                      t "previous section"))

(defun beamer-section-fold-next-subsection ()
  "Move to the next subsection headline.
If already at the last subsection, stay at current position."
  (interactive)
  (beamer-section-fold--goto-headline beamer-section-fold--subsection-regexp
                                      nil "next subsection"))

(defun beamer-section-fold-previous-subsection ()
  "Move to the previous subsection headline.
If already at the first subsection, stay at current position."
  (interactive)
  (beamer-section-fold--goto-headline beamer-section-fold--subsection-regexp
                                      t "previous subsection"))

;;; Mode Definition

(defvar beamer-section-fold-mode-map
  (let ((map (make-sparse-keymap)))
    ;; Section commands
    (define-key map (kbd "C-c s f") 'beamer-section-fold-all)
    (define-key map (kbd "C-c s u") 'beamer-section-fold-unfold-all)
    (define-key map (kbd "C-c s t") 'beamer-section-fold-toggle-at-point)
    (define-key map (kbd "C-c s n") 'beamer-section-fold-next-section)
    (define-key map (kbd "C-c s p") 'beamer-section-fold-previous-section)
    ;; Subsection commands
    (define-key map (kbd "C-c s s f") 'beamer-section-fold-subsection-fold-all)
    (define-key map (kbd "C-c s s u") 'beamer-section-fold-subsection-unfold-all)
    (define-key map (kbd "C-c s s t") 'beamer-section-fold-toggle-at-point)
    (define-key map (kbd "C-c s s n") 'beamer-section-fold-next-subsection)
    (define-key map (kbd "C-c s s p") 'beamer-section-fold-previous-subsection)
    map)
  "Keymap for `beamer-section-fold-mode'.")

;;;###autoload
(define-minor-mode beamer-section-fold-mode
  "Minor mode for folding beamer presentations by section and subsection.

This mode provides commands to fold and unfold beamer frames
and notes based on \\section{} and \\subsection{} headlines.
Headlines remain visible while the content between them can be folded.

Key bindings:
\\{beamer-section-fold-mode-map}"
  :lighter " BmrFold"
  :keymap beamer-section-fold-mode-map
  (if beamer-section-fold-mode
      (progn
        (add-to-invisibility-spec 'beamer-section-fold)
        (message "Beamer section and subsection folding enabled"))
    (beamer-section-fold--clear-all)
    (remove-from-invisibility-spec 'beamer-section-fold)
    (message "Beamer section and subsection folding disabled")))

;;;###autoload
(defun beamer-section-fold-setup ()
  "Enable `beamer-section-fold-mode' in LaTeX buffers that use beamer."
  (when (and (derived-mode-p 'latex-mode 'LaTeX-mode)
             (save-excursion
               (goto-char (point-min))
               (re-search-forward "\\\\documentclass.*{beamer}" nil t)))
    (beamer-section-fold-mode 1)))

(provide 'beamer-section-fold)

;;; beamer-section-fold.el ends here