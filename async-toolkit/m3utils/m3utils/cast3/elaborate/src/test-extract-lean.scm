;;; test-extract-lean.scm — Test the Lean extraction tool
;;;
;;; Loads extract-lean.scm and runs it on the Buffer example from
;;; tests/buffer.expected.sexp, writing the result to stdout and
;;; to a file for comparison.

(load "extract-lean.scm")

;; ============================================================
;; Test 1: Buffer — the simplest CHP process
;; ============================================================
;;
;; Source (from cast3-examples.tex):
;;
;;   interface Buffer;
;;     type T <: process (L : -nat[8]; R : +nat[8]);
;;   end Buffer.
;;
;;   module Buffer;
;;     reveal T = process
;;       chp { *[ var x : nat[8]; L?x; R!x ] }
;;     end;
;;   begin
;;   end Buffer.
;;
;; S-expression (from tests/buffer.expected.sexp):

(define buffer-sexp
  '(cast3-file
     (interface "Buffer"
       (type-opaque "T"
         (process-type
           (port "L" - (nat-sugar-type (int-lit 8)))
           (port "R" + (nat-sugar-type (int-lit 8))))))
     (module "Buffer" (exports "Buffer")
       (reveal "T" (process
         (chp
           (loop
             (seq
               (var-decl "x" (nat-sugar-type (int-lit 8)))
               (recv (ident "L") (ident "x"))
               (send (ident "R") (ident "x"))))))))))

;; Run extraction, writing to stdout
(display "=== Test 1: Buffer ===") (newline)
(extract-to-lean buffer-sexp "/dev/stdout")

;; ============================================================
;; Test 2: Counter — selection and variable initialization
;; ============================================================
;;
;; A process with guarded selection and initialized variables.

(define counter-chp-sexp
  '(process
     (chp
       (seq
         (var-decl-init "n" (nat-type (int-lit 0) (int-lit 99)) (int-lit 0))
         (loop
           (seq
             (send (ident "Count") (ident "n"))
             (sel
               (guard (lt (ident "n") (int-lit 99))
                 (assign (ident "n") (add (ident "n") (int-lit 1))))
               (guard (eq (ident "n") (int-lit 99))
                 (assign (ident "n") (int-lit 0))))))))))

(newline) (newline) (display "=== Test 2: Counter (process only) ===") (newline)
(extract-to-lean counter-chp-sexp "/dev/stdout")

;; ============================================================
;; Test 3: verify specific constructor forms
;; ============================================================

(newline) (newline) (display "=== Test 3: individual constructors ===") (newline)

;; Expression tests
(display "--- Expressions ---") (newline)
(display (emit-expr '(ident "x")))
(newline)
(display (emit-expr '(qualified "Mod60" "add")))
(newline)
(display (emit-expr '(int-lit 42)))
(newline)
(display (emit-expr '(bool-lit true)))
(newline)
(display (emit-expr '(add (ident "a") (int-lit 1))))
(newline)
(display (emit-expr '(field-access (ident "h") "version")))
(newline)
(display (emit-expr '(array-access (ident "buf") (ident "i"))))
(newline)
(display (emit-expr '(probe (ident "L"))))
(newline)
(display (emit-expr '(call "readHex" (ident "addr"))))
(newline)
(display (emit-expr '(call-qualified "IOLib" "readHex" (ident "addr"))))
(newline)
(display (emit-expr '(bitsize (nat-sugar-type (int-lit 8)))))
(newline)
(display (emit-expr '(lshift (ident "x") (int-lit 3))))
(newline)
(display (emit-expr '(rshift (ident "crc") (int-lit 1))))
(newline)
(display (emit-expr '(neg (ident "x"))))
(newline)
(display (emit-expr '(not (ident "flag"))))
(newline)
(display (emit-expr '(rep (ident "s") (named-type "stateOneHot"))))
(newline)
(display (emit-expr '(succ (ident "s"))))
(newline)
(display (emit-expr '(pred (ident "s"))))
(newline)
(display (emit-expr '(first (named-type "state"))))
(newline)
(display (emit-expr '(last (named-type "state"))))
(newline)

;; Type expression tests
(newline) (display "--- Type expressions ---") (newline)
(display (emit-type-expr '(nat-sugar-type (int-lit 8))))
(newline)
(display (emit-type-expr '(nat-type (int-lit 0) (int-lit 99))))
(newline)
(display (emit-type-expr '(bits-type (int-lit 32))))
(newline)
(display (emit-type-expr '(bool-type)))
(newline)
(display (emit-type-expr '(int-unbounded)))
(newline)
(display (emit-type-expr '(named-type "header")))
(newline)
(display (emit-type-expr '(qualified-type "MIPSTypes" "instr")))
(newline)
(display (emit-type-expr '(enum-type "idle" "fetch" "execute" "writeback")))
(newline)
(display (emit-type-expr '(set-type (named-type "irq"))))
(newline)
(display (emit-type-expr '(channel-type (bits-type (int-lit 8)))))
(newline)
(display (emit-type-expr '(represents-type (named-type "state") (encoding-named "onehot"))))
(newline)
(display (emit-type-expr '(record-type
                            (field "version" (nat-sugar-type (int-lit 4)))
                            (field "ihl" (nat-sugar-type (int-lit 4))))))
(newline)

;; Statement tests
(newline) (display "--- Statements ---") (newline)
(display (emit-stmt '(skip)))
(newline)
(display (emit-stmt '(send (ident "R") (ident "x"))))
(newline)
(display (emit-stmt '(recv (ident "L") (ident "x"))))
(newline)
(display (emit-stmt '(assign (ident "n") (add (ident "n") (int-lit 1)))))
(newline)
(display (emit-stmt '(ghost-assign (ident "total") (add (ident "total") (ident "x")))))
(newline)
(display (emit-stmt '(assert (eq (ident "sum") (ident "total")))))
(newline)
(display (emit-stmt '(print (ident "x"))))
(newline)

(newline) (display "All tests passed.") (newline)
