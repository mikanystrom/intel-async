(cast3-file
  (interface "ProcForLoop"
    (func-forward "popcount"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcForLoop" (exports "ProcForLoop")
    (func-def "popcount"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (seq (var-decl "count" (nat-sugar-type (int-lit 8))) (var-decl "i" (nat-sugar-type (int-lit 8))) (seq (assign (ident "count") (int-lit 0)) (assign (ident "i") (int-lit 0)) (loop
          (det-sel
                (guard (lt (ident "i") (int-lit 8))
                  (seq (det-sel
                (guard (bit-and (rshift (ident "x") (ident "i")) (eq (int-lit 1) (int-lit 1)))
                  (assign (ident "count") (add (ident "count") (int-lit 1))))
                (else-guard
                  (skip))) (assign (ident "i") (add (ident "i") (int-lit 1))))))) (assign (ident "popcount") (ident "count")))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "popcount" (ident "v"))))))))))))
