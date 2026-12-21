;;; format.el --- Check or fix the indentation of Lisp files -*- lexical-binding: t; -*-

;;; Commentary:

;; Usage: emacs -Q --batch -L . -l beamer-section-fold-test.el \
;;              -l scripts/format.el [--fix] FILE...
;;
;; Re-indents every FILE the way Emacs does and removes trailing white
;; space.  Without --fix the files are left alone and the exit status is
;; 1 when a file would change.  The test file must be loaded first so
;; that the indentation rules of its macros are known.

;;; Code:

(let* ((fix (member "--fix" command-line-args-left))
       (files (remove "--fix" command-line-args-left))
       (changed nil))
  (setq command-line-args-left nil)
  (dolist (file files)
    (with-current-buffer (find-file-noselect file)
      (let ((before (buffer-string))
            (indent-tabs-mode nil))
        (emacs-lisp-mode)
        (indent-region (point-min) (point-max))
        (delete-trailing-whitespace)
        (cond
         ((string= before (buffer-string))
          (princ (format "format: %s is clean\n" file)))
         (fix
          (save-buffer)
          (princ (format "format: %s reformatted\n" file)))
         (t
          (setq changed t)
          (princ (format "format: %s needs formatting\n" file)))))))
  (kill-emacs (if changed 1 0)))

;;; format.el ends here
