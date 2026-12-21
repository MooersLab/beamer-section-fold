;;; lint.el --- Lint the package files in batch mode -*- lexical-binding: t; -*-

;;; Commentary:

;; Usage: emacs -Q --batch -l scripts/lint.el FILE...
;;
;; Runs checkdoc on every FILE.  Runs package-lint on the first FILE
;; (the package itself) and relint on every FILE when those packages
;; are installed.  Exits with status 1 when checkdoc or relint complain.
;; The package-lint findings are printed but do not fail the run,
;; because the default C-c s key bindings are a known, deliberate
;; finding.

;;; Code:

(require 'checkdoc)
(require 'package)
(package-initialize)

(let ((files command-line-args-left)
      (failed nil))
  (setq command-line-args-left nil)
  ;; checkdoc
  (dolist (file files)
    (with-current-buffer (find-file-noselect file)
      (let ((checkdoc-autofix-flag 'never)
            (checkdoc-diagnostic-buffer "*lint-checkdoc*"))
        (checkdoc-current-buffer t))))
  (with-current-buffer (get-buffer-create "*lint-checkdoc*")
    (goto-char (point-min))
    (while (re-search-forward "^[^*\n].*:[0-9]+: .*$" nil t)
      (setq failed t)
      (princ (format "checkdoc: %s\n" (match-string 0)))))
  (unless failed
    (princ "checkdoc: no problems\n"))
  ;; package-lint
  (if (not (require 'package-lint nil t))
      (princ "package-lint: not installed, skipped\n")
    (with-current-buffer (find-file-noselect (car files))
      (let ((findings (package-lint-buffer)))
        (dolist (finding findings)
          (princ (format "package-lint: %s:%d: %s: %s\n" (car files)
                         (nth 0 finding) (nth 2 finding) (nth 3 finding))))
        (princ (format "package-lint: %d finding(s), not fatal\n"
                       (length findings))))))
  ;; relint
  (if (not (require 'relint nil t))
      (princ "relint: not installed, skipped\n")
    (dolist (file files)
      (let ((complaints (relint-buffer (find-file-noselect file))))
        (dolist (complaint complaints)
          (setq failed t)
          (princ (format "relint: %s: %S\n" file complaint)))))
    (unless failed
      (princ "relint: no problems\n")))
  (kill-emacs (if failed 1 0)))

;;; lint.el ends here
