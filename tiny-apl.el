;;; tiny-apl.el --- Run the TinyAPL REPL in Emacs with jpt-apl-mode -*- lexical-binding: t -*-

;;; Commentary:

;; M-x tiny-apl starts the `tinyapl' executable (with --plain, so its
;; own line editor is not used) in a comint buffer called *TinyAPL* and
;; turns on `jpt-apl-mode' there, so the TinyAPL header and the Tab
;; key cords work.  Input goes through Emacs, not the REPL's own
;; backtick prefix.
;;
;; The REPL exits on an empty line; press M-x tiny-apl again to restart it.

;;; Code:

(require 'comint)
(require 'jpt-apl-mode)

(defgroup tiny-apl nil
  "Run the TinyAPL REPL in Emacs."
  :group 'languages
  :prefix "tiny-apl-")

(defcustom tiny-apl-program "tinyapl"
  "Name or path of the TinyAPL executable."
  :type 'string)

(defcustom tiny-apl-arguments '("--plain")
  "Arguments passed to `tiny-apl-program'.
--plain turns off the REPL's line editor, which does not suit comint."
  :type '(repeat string))

(defconst tiny-apl-prompt-regexp "^      "
  "The TinyAPL REPL prompt is six spaces.")

(defvar tiny-apl-mode-map
  (let ((map (make-sparse-keymap)))
    (set-keymap-parent map comint-mode-map)
    (define-key map (kbd "<tab>") #'jpt-apl-match-keycord)
    map))

(define-derived-mode tiny-apl-mode comint-mode "TinyAPL"
  "Major mode for the TinyAPL REPL.
It sets `jpt-apl-dialect' to `tinyapl' for this buffer (the mode name does not
contain \"tinyapl\", so detection would not find it)."
  (setq-local jpt-apl-dialect 'tinyapl)
  (setq-local comint-prompt-regexp tiny-apl-prompt-regexp)
  (setq-local comint-use-prompt-regexp t)
  (setq-local comint-process-echoes nil)
  (setq-local comint-prompt-read-only nil))

;;;###autoload
(defun tiny-apl ()
  "Run TinyAPL in a *TinyAPL* comint buffer with `jpt-apl-mode' on.
If it is already running, just switch to the buffer."
  (interactive)
  (let ((program (executable-find tiny-apl-program))
        (buffer (get-buffer-create "*TinyAPL*")))
    (unless program
      (user-error "Cannot find %s; set `tiny-apl-program'" tiny-apl-program))
    (unless (comint-check-proc buffer)
      (with-current-buffer buffer
        (let ((coding-system-for-read 'utf-8-unix)
              (coding-system-for-write 'utf-8-unix))
          (apply #'make-comint-in-buffer "TinyAPL" buffer program nil
                 tiny-apl-arguments))
        (tiny-apl-mode)
        (jpt-apl-mode 1)))
    (pop-to-buffer buffer)))

(provide 'tiny-apl)

;;; tiny-apl.el ends here
