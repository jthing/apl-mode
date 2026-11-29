;;; jpt-apl-mode.el --- APL minor mode -*- lexical-binding: t; -*-

;; Copyright © 2023- Pandora Norge
;; Author: John Thingstad
;; Created: 2 mar. 2023
;; Maintainer: jpthing@online.no

;; This file is not part of GNU Emacs

;;; License:
;;
;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see
;; <http://www.gnu.org/licenses/>

;;; Commentary:

;; It also supports TinyAPL (https://github.com/RubenVerg/tinyapl); see
;; `jpt-apl-dialect' and `jpt-apl-tinyapl-setup'.
;;
;; This code gives a APL interface to Emacs for april - a common lisp embedded APL language
;; See: https://github.com/phantomics/april
;; The interface inspired by https://tryapl.org as I was not that happy with the gnu-apl-mode
;; interface. The unicode characters of APL are entered with two key strokes and a tab - called a cord.
;; They are a mnemonic where the keys when combined look simular to what the unicode chacter looks like.
;; I find that makes them more intuitive and easy to remember.
;;
;; Examples:
;;   aa<tab> → ⍺,  xx<tab> → ×, 0~<tab> → ⍬, <><tab> → ◊
;;
;; There is a optional header which displays the APL characters. When you click them they are entered in the code
;; at the cursor position. When you hover over them a popup is displayed. I contains: the operator, the monadic and
;; dyadic meaning and the key cord. You can enter the key cord from the keyboard if you don't want to mouse-click the
;; header character.
;;

;;; Technical issues:

;; go here

;;; Code:

;; Data used for entering APL unicode chacters and making the toolbar.

(require 'cl-lib)
(require 'subr-x)

(defvar-local jpt-apl-exclude-plist
    (list
     :ascii  '(?+ ?- ?! ?\? ?= ?~ ?| ?/ ?\\ ?, ?. ?@ ?&)
     :dyalog '(?⍞ ?⌶ ?&)
     :gnu    '(?⍹ ?⍶)
     ;; april/Dyalog glyphs that TinyAPL does not have
     :tinyapl-unused '(?○ ?⍀ ?⌽ ?⌺ ?⌶ ?◊)))

(make-variable-buffer-local
 (defvar jpt-apl-data
   '((?← "assign" ?< ?-) (?→ "branch" ?- ?>)
     (?+ "conjugate/plus") (?- "negate/minus")
     (?× "direction/times" ?x ?x) (?÷ "reciprocal/divide" ?: ?-)
     (?⍟ "ln/log" ?* ?o) (?! "factorial/binomial") (?\? "roll/deal")
     (?⌹ "matrix inverse/matrix divide" ?\[ ?-) (?○ "pi times/circular" ?O ?O)
     (?| "magnitude/residue") (?⌈ "ceiling/maximum" ?7 ?7) (?⌊ "floor/minimum" ?l ?l) (?⊥ "decode" ?| ?_)
     (?⊤ "encode" ?T ?T) (?⊣ "same/left" ?- ?|) (?⊢ "same/right" ?| ?-)
     (?= "equal") (?≠ "unique mask/not equal" ?= ?/) (?≤ "less or equal to" ?< ?=) (?≥ "greater or equal to" ?> ?=)
     (?≡ "depth/match" ?= ?=) (?≢"tally/not match" ?7 ?=)
     (?∨ "Greatest common divisor/or" ?v ?v) (?∧ "lowest common multiple/and" ?^ ?^) (?⍱ "nand" ?v ?~) (?⍲ "nor" ?^ ?~)
     (?↑ "mix/take" ?^ ?|) (?↓ "split/drop" ?v ?|) (?⊂ "enclose/partial enclose" ?\( ?\() (?⊃ "first/pick" ?\) ?\))
     (?⊆ "nest/partition" ?\( ?_) (?⌷ "index" ?| ?\]) (?⍋ "grade up" ?A ?|) (?⍒ "grade down" ?V ?|)
     (?⍳ "indices/indices of" ?i ?i) (?⍸ "where/where index" ?i ?_) (?∊ "enlist/member of" ?e ?e) (?⍷ "find" ?e ?_)
     (?∪ "unique/union" ?u ?u) (?∩ "intersection" ?n ?n) (?~ "not/without")
     (?/ "replicate/reduce") (?\\ "expand/scan")
     (?⌿ "replicate first/reduce first" ?/ ?-) (?⍀ "expand first/scan first" ?\\ ?-)
     (?, "ravel/catenate/laminate") (?⍪ "table/catenate first" ?, ?-) (?⍴ "shape/reshape" ?p ?p) (?⌽ "reverse/rotate" ?O ?|)
     (?⊖ "reverse first/rotate first" ?O ?-) (?⍉ "transpose/reorder axis" ?O ?\\)
     (?¨ "each" ?: ?:) (?⍨ "constant/self/swap" ?~ ?:) (?⍣ "repeat" ?* ?:) (?. "outer product (.∘)/inner product")
     (?∘ ".∘ outer product & ∘ curry/compose" ?o ?o) (?⍤ "rank/atop" ?o ?:) (?⍥ "over" ?O ?:)
     (?@ "at") (?⍞ "Character input/output" ?\[ ?\')
     (?⎕ "system name" ?\[ ?\]) (?⍠ "variant" ?\[ ?:) (?⌸ "index key/key" ?\[ ?=) (?⌺ "stencil" ?\[ ?<) (?⌶ "I-beam" ?T ?_)
     (?◊ "statement separator" ?< ?>) (?⍝ "comment" ?o ?n)
     (?⍵ "right argument/right operand" ?w ?w) (?⍹ "values as OP" ?w ?_) (?⍺ "left argument/left operand" ?a ?a) (?⍶ "values as OP" ?a ?_)
     (?∇ "recursion" ?v ?-) (?& "spawn")
     (?¯ "negative" ?- ?-) (?⍬ "empty numeric vector" ?0 ?~))))

;;
;; TinyAPL
;; See: https://github.com/RubenVerg/tinyapl (glyphs: src/TinyAPL/Glyphs.hs)
;;
;; Each spec is (CHAR HELP CORD).  CORD is a two character string, typed
;; followed by <tab>.  Specs whose CHAR is already in `jpt-apl-data' replace
;; that entry (TinyAPL meaning differs); the others are appended.  Cords only
;; have to be unique within one dialect.
;;

(defconst jpt-apl-tinyapl-spec
  '(;; syntax
    (?⟨ "vector start" "<[") (?⟩ "vector end" "]>")
    (?⦅ "train start" "(|") (?⦆ "train end" "|)")
    (?⦃ "struct start" "{{") (?⦄ "struct end" "}}")
    (?⊏ "wrap" "c(") (?⊐ "unwrap" "c)")
    (?⦋ "extra arguments start" "[(") (?⦌ "extra arguments end" "])")
    (?⟃ "inline comment start" "/*") (?⟄ "inline comment end" "*/")
    (?‿ "tie" "__") (?· "nothing" ",,") (?■ "exit" "##")
    (?⍰ "ternary start" "?_") (?⍠ "ternary end" "[:")
    (?⍘ "string escape" "'_") (?ᴊ "imaginary" "jj") (?∞ "infinity" "88")
    (?⏨ "exponent" "EE") (?⋄ "statement separator" "<>")
    (?↩ "modify assign" "<~") (?↚ "private assign" "<:") (?⇇ "constant assign" ":=")
    (?∆ "delta" "dd") (?⍙ "delta bar" "d_") (?ɛ "epsilon" "e-") (?∻ "cilde, empty character vector" ":~")
    ;; functions
    (?√ "square root/root" "rt") (?⸠ "round" ".l") (?⊕ "cartesian/complex from cartesian" "O+")
    (?⊗ "polar/complex from polar" "Ox") (?⍮ "pair/pair" ";,")
    (?⊖ "reverse/rotate" "O-") (?⌿ "replicate" "/-") (?⍪ "catenate" ",-")
    (?⊇ "last/select" ")_") (?⊲ "precedes" "<|") (?⊳ "succeeds" "|>")
    (?⊴ "precedes or identical" "<_") (?⊵ "succeeds or identical" ">_")
    (?⇂ "minimal" "_v") (?↾ "maximal" "_^")
    (?∡ "phase" "/_") (?ℜ "real" "Re") (?ℑ "imaginary part" "Im")
    (?§ "symmetric difference" "ss") (?ϼ "rank" "rr") (?↗ "raise" "^/")
    (?⋵ "histogram" "e|") (?⋷ "mask" "e/") (?⧺ "increment" "++") (?ⵧ "decrement" "-_")
    (?… "range" "..") (?߹ "keys and values" "kv") (?‥ "inverted table" ",.")
    (?⫇ "group" "gg") (?⍎ "execute" "ex") (?⍕ "format" "fm")
    ;; adverbs
    (?⍨ "selfie/swap" "~:") (?↟ "on prefixes" "^:") (?↡ "on suffixes" "v:")
    (?ᐵ "each left" ":<") (?ᑈ "each right" ":>") (?ᑣ "boxed" "bx") (?ᑒ "on contents" "cn")
    (?◡ "on cells" "u_") (?◠ "on scalars" "n_") (?⊞ "table" "[+") (?⫤ "identity" "|=")
    (?⌓ "on simple scalars" "s_") (?⑴ "origin one" "1)") (?⤺ "backward" "~<")
    (?∵ "bitwise" "b:") (?ᓗ "cells left" "c<") (?ᓚ "cells right" "c>")
    ;; conjunctions
    (?∘ "after" "oo") (?⍥ "over" "O:") (?⍛ "before" "o,") (?⊸ "left hook" "-o")
    (?⟜ "right hook" "o-") (?⸚ "mirror" "~-") (?⇾ "left fork" "=>") (?⇽ "right fork" "=<")
    (?⁖ "valences" ":.") (?⍢ "under" "o_") (?∙ "inner product" "o.") (?⫣ "lev" "|<")
    (?⊩ "dex" ">|") (?« "fork A" "<<") (?» "fork B" ">>") (?≈ "approximate" "~~")
    (?⬚ "fill" "fl"))
  "TinyAPL glyph specs: (CHAR HELP CORD).  See `jpt-apl-tinyapl-data'.")

(defconst jpt-apl-tinyapl-data
  (mapcar (lambda (spec)
            (cl-destructuring-bind (code help cord) spec
              (list code help (aref cord 0) (aref cord 1))))
          jpt-apl-tinyapl-spec)
  "TinyAPL additions and overrides in the format of `jpt-apl-data'.")

(defun jpt-apl-dialect-data (dialect base)
  "Return the glyph data of DIALECT (`april' or `tinyapl') built from BASE."
  (if (not (eq dialect 'tinyapl))
      base
    (let ((over jpt-apl-tinyapl-data) result)
      (dolist (entry base)
        (let ((new (assq (car entry) over)))
          (push (or new entry) result)
          (when new (setq over (remq new over)))))
      (append (nreverse result) over))))

;;
;; Custom
;;

(defgroup jpt-apl-header nil
  "APL: toolbar support."
  :group 'jpt-apl
  :link '(emacs-commentary-link :tab "Commentary" "jpt-apl-mode.el")
  :prefix "jpt-apl-")

(defcustom jpt-apl-use-header t
  "Non-nil means APL should display the header"
  :type 'boolean)

(defcustom jpt-apl-exclude '(:ascii :dyalog)
  "Determines which apl characters are displayed in the header.
The default is to exclude ASCII characters and those that are used
by Dyalog but not april.
Nil allows all APL characters. Options: :ascii :dyalog :gnu
In the tinyapl dialect :dyalog and :gnu are ignored (TinyAPL uses those
glyphs) and :tinyapl-unused is always applied."
  :type '(repeat symbol))

(defcustom jpt-apl-dialect nil
  "Which APL dialect the cords and the header use.
One of the symbols `april' or `tinyapl'.  Nil means detect it: a buffer
visiting a *.tinyapl file, or whose major mode name contains \"tinyapl\",
uses tinyapl, everything else april."
  :type '(choice (const :tag "Detect" nil)
                 (const april) (const tinyapl))
  :safe #'symbolp)

(defcustom jpt-apl-mode-global nil
  "non-nil means the apl header and key cords are available in all Emacs buffers.
Othewise they are available only only in lisp buffers and at the repl
For beginners it is probaly better to leave it at nil"
  :type 'boolean)

(defvar jpt-apl-mode-hook nil)

;;
;; header
;;

(defvar-local jpt-apl-cord-map nil
  "Stores alist of (keycord . code) maps")

(defvar-local jpt-apl-used-data nil
  "jpt-apl-data, but filtered to remove entries specified by jpt-apl-exclude.")

(defvar-local jpt-apl-insert-header t
  "Used in jpt-apl-maybe-header to toggle apl header bar on and off")

(defun get-code (data) (car data))

(defun get-help-string (data)
  (if (= (length data) 4)
      (cl-destructuring-bind (code help-string key1 key2) data
	(let ((help-list (string-split help-string "/")))
	  (format "%c\n%s\n%s\n%c %c %s"
		  code
		  (car help-list)
		  (if (null (cadr help-list)) "" (cadr help-list))
		  key1 key2 "tab")))
    (cl-destructuring-bind (code help-string) data
      (let ((help-list (string-split help-string "/")))
	(format "%c\n%s\n%s\n"
		code
		(car help-list)
		(if (null (cadr help-list)) "" (cadr help-list)))))))

(defun buttonize-entry (entry)
  (let ((button
	 (buttonize (char-to-string (get-code entry))
		    (lambda (data) (insert-char data))
		    (get-code entry)
		    (get-help-string entry))))
    (add-face-text-property 0 (length button) '(:underline nil) nil button)
    button))

(defun jpt-apl-make-header ()
  "Returns a string of text-buttons. Each button is a APL character.
For each button:
Left mouse click inserts character at the cursor in the file.
Mouseover shows the key explanation in the form:
- APL character
- monadic meaning
- dyadic meaning
- keystroke
Keystroke are a triplet of characters two ASCII and a tab that generate the
APL character. The kestroke can always be entered instead of clicking the key."
  (let (button-list)
    (dolist (entry jpt-apl-used-data)
      (push " " button-list)
      (push (buttonize-entry entry) button-list))
    (nreverse button-list)))

(defun jpt-apl-insert-header ()
  (setq-local header-line-format (jpt-apl-make-header)))

(defun jpt-apl-remove-header ()
  (setq-local header-line-format nil))

(defun jpt-apl-maybe-header ()
  "When jpt-apl-use-header is set display header.
Toggle it on/off in sync with the enable/disable cycle of the mode"
  (when jpt-apl-use-header
    (if jpt-apl-insert-header
	(progn
	  (jpt-apl-insert-header)
	  (setq-local jpt-apl-insert-header nil))
      (jpt-apl-remove-header)
      (setq-local jpt-apl-insert-header nil))))
;;
;; Convert jpt-apl-data to keymap
;; Returns:
;; (let ((map (make-keymap)))
;;   (define-key map (kbd "x x <tab>") (lambda () (insert-char ?×)))
;;   ...)
;;

(defun jpt-apl-make-cord-map (data)
  (dolist (entry data)
    (when (= (length entry) 4)
      (cl-destructuring-bind (u _ c1 c2) entry
	(let ((cord (concat (list c1) (list c2))))
	  (push `(,cord . ,u) jpt-apl-cord-map))))))

(defun jpt-apl-match-keycord ()
  "Replace the two characters before point by the APL character of their cord.
If they are not a cord, do what TAB normally does."
  (interactive)
  (let* ((cord (and (>= (- (point) (line-beginning-position)) 2)
                    (buffer-substring-no-properties (- (point) 2) (point))))
         (code (and cord (cdr (assoc cord jpt-apl-cord-map)))))
    (if code
        (progn (delete-char -2)
               (insert-char code))
      (call-interactively (or (lookup-key global-map (kbd "TAB")) #'indent-for-tab-command)))))

(defun jpt-apl-merge-entries (exclude-filter char-plist)
  (let (result)
    (while exclude-filter
      (setq result (cl-union (plist-get char-plist (car exclude-filter)) result))
      (setq exclude-filter (cdr exclude-filter)))
    result
    ))

(defun jpt-apl-filter-data (data exclude-filter exclude-plist)
  (if-let* ((it (jpt-apl-merge-entries exclude-filter exclude-plist)))
      (cl-remove-if (lambda (elt) (member (car elt) it)) data)
    data))

(defun jpt-apl-current-dialect ()
  "Return the dialect for this buffer: `april' or `tinyapl'."
  (cond (jpt-apl-dialect)
        ((or (and buffer-file-name (string-match-p "\\.tinyapl\\'" buffer-file-name))
             (string-match-p "tinyapl" (symbol-name major-mode)))
         'tinyapl)
        (t 'april)))

(defun jpt-apl-init ()
  (let* ((dialect (jpt-apl-current-dialect))
         (exclude (if (eq dialect 'tinyapl)
                      (append '(:tinyapl-unused) (remq :gnu (remq :dyalog jpt-apl-exclude)))
                    jpt-apl-exclude)))
    (setq-local jpt-apl-used-data
                (jpt-apl-filter-data (jpt-apl-dialect-data dialect jpt-apl-data)
                                     exclude jpt-apl-exclude-plist))
    ;; Rebuild: the map depends on the dialect, so never reuse an old one.
    (setq-local jpt-apl-cord-map nil)
    (jpt-apl-make-cord-map jpt-apl-used-data))
  (jpt-apl-maybe-header))

;;;###autoload
(defun jpt-apl-tinyapl-setup ()
  "Turn on `jpt-apl-mode' automatically when visiting *.tinyapl files."
  (interactive)
  (add-hook 'find-file-hook
            (lambda ()
              (when (and buffer-file-name
                         (string-match-p "\\.tinyapl\\'" buffer-file-name))
                (jpt-apl-mode 1)))))

;;;###autoload
(define-minor-mode jpt-apl-mode
  "Minor mode for entering apl characters"
  :global nil
  :init-value nil
  :lighter " APL"
  :keymap (let ((map (make-sparse-keymap)))
	    (define-key map (kbd "<tab>") #'jpt-apl-match-keycord)
	    map))

(add-hook 'jpt-apl-mode-hook #'jpt-apl-init)


(provide 'jpt-apl-mode)
