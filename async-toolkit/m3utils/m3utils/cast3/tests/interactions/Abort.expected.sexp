(cast3-file
  (interface "Abort"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Abort" (exports "Abort")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (lt (ident "x") (int-lit 256))
                  (send (ident "R") (ident "x")))
                (else-guard
                  (abort))))))))))))
