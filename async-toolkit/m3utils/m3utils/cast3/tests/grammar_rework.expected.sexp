(cast3-file
  (interface "Arith"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Arith" (exports "Arith")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assert (le (add (ident "a") (ident "b")) (int-lit 255))) (send (ident "R") (add (ident "a") (ident "b"))))))))))
  (interface "DetSel"
    (type-opaque "T" (process-type
        (port "X" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DetSel" (exports "DetSel")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "X") (ident "x")) (det-sel
                (guard (lt (ident "x") (int-lit 128))
                  (send (ident "R") (int-lit 0)))
                (guard (ge (ident "x") (int-lit 128))
                  (send (ident "R") (int-lit 1)))))))))))
  (interface "ForwardTest"
    (func-forward "helper"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded))
    (func-def "main"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "main") (add (call "helper" (ident "x")) (int-lit 1)))))
  (interface "Super"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (interface "Sub"
    (import (ident "Super"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (reveal-partial (ident "T") (field-access (ident "Super") "T")))
  (interface "AbortDemo"
    (type-opaque "T" (process-type
        (port "X" - (nat-sugar-type (int-lit 8))))))
  (module "AbortDemo" (exports "AbortDemo")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "X") (ident "x")) (sel
                (guard (gt (ident "x") (int-lit 200))
                  (abort))
                (guard (le (ident "x") (int-lit 200))
                  (skip))))))))))
  (interface "Bases"
    (const-def "HEX_MASK" (int-lit 255))
    (const-def "BIN_PAT" (int-lit 170))
    (const-def "OCT_VAL" (int-lit 255))
    (const-def "BIG_BASE" (int-lit 1295))))
