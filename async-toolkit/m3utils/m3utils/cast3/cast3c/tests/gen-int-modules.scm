;; gen-int-modules.scm — Generate UInt/SInt .i3/.m3 modules for cast3c builds
;;
;; Scheme rewrite of gen-int-modules.py.  Reads *.imports files from
;; a build source directory, generates M3 interface/module pairs for
;; each integer type, plus an int-types.mk m3makefile fragment.
;;
;; Usage:
;;   (define *build-src-dir* "build/src/")
;;   (load "gen-int-modules.scm")
;;
;; Or from a shell script:
;;   mscheme -e '(define *build-src-dir* "build/src/") (load "gen-int-modules.scm")'
;;
;; April 15, 2026

;; ===================================================================
;; Helpers
;; ===================================================================

(define NL (string #\newline))

(define (string-join lst sep)
  (if (null? lst) ""
      (let loop ((rest (cdr lst)) (acc (car lst)))
        (if (null? rest) acc
            (loop (cdr rest) (string-append acc sep (car rest)))))))

;; Exponentiation: base^exp for non-negative integer exp.
(define (expt-int base exp)
  (if (= exp 0) 1
      (* base (expt-int base (- exp 1)))))

;; Format integer as M3 hex literal: 16_XXXX
;; For negative values: -16_XXXX
(define (fmt-m3-hex val)
  (if (< val 0)
      (string-append "-16_" (number->string (- val) 16))
      (string-append "16_" (number->string val 16))))

;; Format as M3 integer literal (hex for large absolute values).
(define (fmt-m3-int val)
  (if (> (abs val) 255)
      (fmt-m3-hex val)
      (number->string val)))

;; Uppercase a hex string (number->string 16 may produce lowercase).
(define (upcase-hex s)
  (let loop ((i 0) (acc '()))
    (if (>= i (string-length s)) (list->string (reverse acc))
        (let ((c (string-ref s i)))
          (loop (+ i 1)
                (cons (cond ((char=? c #\a) #\A)
                            ((char=? c #\b) #\B)
                            ((char=? c #\c) #\C)
                            ((char=? c #\d) #\D)
                            ((char=? c #\e) #\E)
                            ((char=? c #\f) #\F)
                            (else c))
                      acc))))))

(define (fmt-m3-hex-upper val)
  (if (< val 0)
      (string-append "-16_" (upcase-hex (number->string (- val) 16)))
      (string-append "16_" (upcase-hex (number->string val 16)))))

(define (fmt-m3-int-upper val)
  (if (> (abs val) 255)
      (fmt-m3-hex-upper val)
      (number->string val)))

(define (hex-upper val)
  (upcase-hex (number->string val 16)))

;; Check if the type fits in a native M3 INTEGER.
;; UInt: width <= 63 (unsigned [0..2^w-1])
;; SInt: width <= 64 (signed [-2^(w-1)..2^(w-1)-1])
(define (is-native? kind width)
  (if (equal? kind "UInt")
      (<= width 63)
      (<= width 64)))

;; Ensure trailing slash on directory path.
(define (ensure-slash dir)
  (if (and (> (string-length dir) 0)
           (not (char=? (string-ref dir (- (string-length dir) 1)) #\/)))
      (string-append dir "/")
      dir))

;; ===================================================================
;; Read .imports files and collect type set
;; ===================================================================

;; Read all S-expressions from a file into a list.
(define (read-all-sexps filename)
  (call-with-input-file filename
    (lambda (port)
      (let loop ((acc '()))
        (let ((x (read port)))
          (if (eof-object? x)
              (reverse acc)
              (loop (cons x acc))))))))

;; Extract (kind . width) pairs from a single S-expression.
;; Matches dotted pairs like (UInt . 8), (SInt . 16), (UIntOps . 32), etc.
(define (extract-types-from-sexp sexp)
  (cond
    ((not (pair? sexp)) '())
    ;; Dotted pair: (symbol . number)
    ((and (symbol? (car sexp)) (number? (cdr sexp)))
     (let ((kind (symbol->string (car sexp)))
           (width (cdr sexp)))
       (cond
         ((or (equal? kind "UInt") (equal? kind "SInt"))
          (list (cons kind width)))
         ((equal? kind "UIntOps")
          (list (cons "UInt" width)))
         ((equal? kind "SIntOps")
          (list (cons "SInt" width)))
         ((equal? kind "UIntChan")
          (list (cons "UInt" width)))
         (else '()))))
    ;; Proper list or nested pair: recurse
    (else
     (append (extract-types-from-sexp (car sexp))
             (extract-types-from-sexp (cdr sexp))))))

;; Collect all types from all .imports files in a directory.
;; Uses system() to list files, reads the listing from a temp file.
(define (collect-types-from-dir dir)
  (let ((listing-file (string-append dir ".imports-listing.tmp")))
    (system (string-append "ls " dir "*.imports > " listing-file " 2>/dev/null || true"))
    (let ((files (call-with-input-file listing-file
                   (lambda (port)
                     (let loop ((acc '()))
                       (let ((line (read-line port)))
                         (if (eof-object? line)
                             (reverse acc)
                             (loop (cons line acc)))))))))
      (system (string-append "rm -f " listing-file))
      (let loop ((fs files) (types '()))
        (if (null? fs) types
            (let ((sexps (read-all-sexps (car fs))))
              (loop (cdr fs)
                    (append types
                            (apply append
                                   (map extract-types-from-sexp sexps))))))))))

;; Deduplicate and sort type pairs.
(define (dedup-types types)
  (let loop ((ts types) (seen '()) (acc '()))
    (if (null? ts)
        (reverse acc)
        (let ((t (car ts)))
          (if (member t seen)
              (loop (cdr ts) seen acc)
              (loop (cdr ts) (cons t seen) (cons t acc)))))))

(define (type< a b)
  (or (string<? (car a) (car b))
      (and (equal? (car a) (car b))
           (< (cdr a) (cdr b)))))

(define (sort-types types)
  (sort types type<))

;; ===================================================================
;; Generate .i3 interface file
;; ===================================================================

(define (gen-interface kind width dir)
  (let* ((name (string-append kind (number->string width)))
         (native (is-native? kind width))
         (signed (equal? kind "SInt"))
         (lines '()))

    (define (emit line) (set! lines (cons line lines)))

    (emit (string-append "INTERFACE " name ";"))
    (emit "IMPORT Mpz; IMPORT NativeInt, DynamicInt; <*NOWARN*>IMPORT Word;")
    (emit (string-append "CONST Width = " (number->string width)
                         "; CONST Signed = " (if signed "TRUE" "FALSE") ";"))
    (emit "VAR(*CONST*) Min, Max : Mpz.T;")

    (if native
        (begin
          (if signed
              (if (= width 64)
                  (emit "TYPE T = INTEGER;")
                  (let ((lo (- (expt-int 2 (- width 1))))
                        (hi (- (expt-int 2 (- width 1)) 1)))
                    (emit (string-append "TYPE T = [ " (fmt-m3-int-upper lo)
                                         " .. " (fmt-m3-int-upper hi) " ];"))))
              (if (= width 63)
                  (emit "TYPE T = CARDINAL;")
                  (let ((hi (- (expt-int 2 width) 1)))
                    (emit (string-append "TYPE T = [ 16_0 .. "
                                         (fmt-m3-hex-upper hi) " ];")))))
          (emit "")
          (emit "CONST Wide = FALSE;")
          (emit "")
          (emit "CONST Mask = Word.Minus(Word.Shift(1, Width), 1);")
          (emit "CONST NotMask = Word.Not(Mask);"))
        (begin
          (emit "")
          (emit "TYPE T = DynamicInt.T;")
          (emit "")
          (emit "CONST Wide = TRUE;")
          (emit "")
          (emit "VAR(*CONST*) Mask, NotMask : Mpz.T;")))

    (emit (string-append "CONST Brand = \"" name "\";"))
    (emit "")
    (emit "PROCEDURE ForceRange(VAR tgt : T; src : T);")
    (emit "")
    (emit (string-append "END " name "."))

    (let ((content (string-append (string-join (reverse lines) NL) NL)))
      (call-with-output-file (string-append dir name ".i3")
        (lambda (port) (display content port))))))

;; ===================================================================
;; Generate .m3 module file
;; ===================================================================

(define (gen-module kind width dir)
  (let* ((name (string-append kind (number->string width)))
         (native (is-native? kind width))
         (signed (equal? kind "SInt"))
         (lines '()))

    (define (emit line) (set! lines (cons line lines)))

    (emit (string-append "MODULE " name ";"))
    (emit "IMPORT Mpz; IMPORT Word; IMPORT CspDebug, Debug; IMPORT NativeInt, DynamicInt;")

    (if native
        (begin
          (emit "PROCEDURE ForceRange(VAR tgt : T; src : T) =")
          (emit "  BEGIN tgt := Word.And(src, Mask) END ForceRange;"))
        (begin
          (emit "PROCEDURE ForceRange(VAR tgt : T; src : T) =")
          (emit "  BEGIN")
          (emit "    Mpz.and(tgt, src, Mask);")
          (if signed
              (begin
                (emit "    IF Mpz.tstbit(tgt, Width - 1) = 1 THEN")
                (emit "      Mpz.com(tgt, tgt);")
                (emit "      Mpz.and(tgt, tgt, Mask);")
                (emit "      Mpz.sub(tgt, tgt, One)")
                (emit "    END")))
          (emit "  END ForceRange;")))

    (emit "")
    (if native
        (emit "VAR One : INTEGER;")
        (emit "VAR One : T;"))
    (emit "BEGIN")

    (if native
        (let ((lo (if signed (- (expt-int 2 (- width 1))) 0))
              (hi (if signed
                      (- (expt-int 2 (- width 1)) 1)
                      (- (expt-int 2 width) 1))))
          (emit "  Min := Mpz.New();")
          (emit "  Max := Mpz.New();")
          (emit (string-append "  Mpz.init_set_si(Min, " (fmt-m3-int-upper lo) ");"))
          (emit (string-append "  Mpz.init_set_si(Max, " (fmt-m3-int-upper hi) ");"))
          (emit "  One := 1;"))
        (let ((lo-str (if signed
                          (string-append "-" (hex-upper (expt-int 2 (- width 1))))
                          "0"))
              (hi-str (hex-upper (if signed
                                     (- (expt-int 2 (- width 1)) 1)
                                     (- (expt-int 2 width) 1)))))
          (emit "  Min := Mpz.New();")
          (emit "  Max := Mpz.New();")
          (emit (string-append "  EVAL Mpz.init_set_str(Min, \"" lo-str "\", 16);"))
          (emit (string-append "  EVAL Mpz.init_set_str(Max, \"" hi-str "\", 16);"))
          (emit "  Mask := Mpz.New();")
          (emit "  NotMask := Mpz.New();")
          (emit "  Mpz.set_ui   (Mask, 1);")
          (emit "  Mpz.LeftShift(Mask, Mask, Width);")
          (emit "  Mpz.sub_ui   (Mask, Mask, 1);")
          (emit "  Mpz.com      (NotMask, Mask);")
          (emit "  One := Mpz.NewInt(1);")))

    (emit (string-append "END " name "."))

    (let ((content (string-append (string-join (reverse lines) NL) NL)))
      (call-with-output-file (string-append dir name ".m3")
        (lambda (port) (display content port))))))

;; ===================================================================
;; Generate m3makefile entries
;; ===================================================================

(define (gen-makefile-entries kind width)
  (let* ((name (string-append kind (number->string width)))
         (native (is-native? kind width)))
    (list (string-append "Module (\"" name "\")")
          (string-append "derived_interface(\"" name "Ops\", HIDDEN)")
          (string-append "derived_implementation(\"" name "Ops\")"))))

;; ===================================================================
;; Main
;; ===================================================================

(define (gen-int-modules dir)
  (let* ((dir (ensure-slash dir))
         (raw-types (collect-types-from-dir dir))
         ;; Always need UInt1 for Node
         (all-types (cons (cons "UInt" 1) raw-types))
         (types (sort-types (dedup-types all-types)))
         (mk-lines '()))

    ;; Generate files for each type
    (for-each
     (lambda (t)
       (let ((kind (car t))
             (width (cdr t)))
         (gen-interface kind width dir)
         (gen-module kind width dir)
         ;; Generate Ops instantiation files directly
         (let* ((name (string-append kind (number->string width)))
                (native (is-native? kind width))
                (ops-kind (if native "NarrowIntOps" "WideIntOps"))
                (ops-name (string-append name "Ops")))
           (call-with-output-file (string-append dir ops-name ".i3")
             (lambda (p) (display (string-append "INTERFACE  " ops-name " = " ops-kind " (" name ") END " ops-name ".\n") p)))
           (call-with-output-file (string-append dir ops-name ".m3")
             (lambda (p) (display (string-append "MODULE  " ops-name " = " ops-kind " (" name ") END " ops-name ".\n") p))))
         (set! mk-lines (append mk-lines (gen-makefile-entries kind width)))

         ;; Node for UInt1
         (if (and (equal? kind "UInt") (= width 1))
             (set! mk-lines (append mk-lines
               (list "Node (\"UInt1\", \"UInt1\")"))))))
     types)

    ;; Channel for each UIntChan width found in imports
    (for-each
     (lambda (t)
       (let ((kind (car t)) (width (cdr t)))
         (if (equal? kind "UIntChan")
             (let ((name (string-append "UInt" (number->string width))))
               (set! mk-lines (append mk-lines
                 (list (string-append "Channel (\"" name "\", \"" name "\")"))))))))
     raw-types)

    ;; Write makefile fragment
    (call-with-output-file (string-append dir "int-types.mk")
      (lambda (port)
        (display (string-append (string-join mk-lines NL) NL) port)))

    ;; Report
    (display (string-append "Generated " (number->string (length types))
                            " int type modules: "
                            (string-join
                             (map (lambda (t) (string-append (car t) (number->string (cdr t))))
                                  types)
                             ", ")))
    (newline)))

;; Run with *build-src-dir* if set before loading this file.
;; Usage: (define *build-src-dir* "build/src/") (load "gen-int-modules.scm") (gen-int-modules *build-src-dir*)
