(cast3-file
  (interface "WaitShorthand"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "WaitShorthand" (exports "WaitShorthand")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (sel
                (guard (probe (ident "R"))
                  (skip))) (send (ident "R") (ident "x"))))))))))
