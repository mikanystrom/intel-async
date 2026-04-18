(cast3-file
  (interface "GuardScoping"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "GuardScoping" (exports "GuardScoping")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (lt (ident "x") (int-lit 128))
                  (seq (var-decl "lo" (nat-sugar-type (int-lit 8))) (chp-block (seq (assign (ident "lo") (mul (ident "x") (int-lit 2))) (send (ident "R") (ident "lo"))))))
                (else-guard
                  (seq (var-decl "hi" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "hi") (bit-range (ident "x") (int-lit 7) (int-lit 0))) (send (ident "R") (ident "hi"))))))))))))))))
