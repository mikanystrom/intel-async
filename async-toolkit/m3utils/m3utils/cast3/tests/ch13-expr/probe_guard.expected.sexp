(cast3-file
  (interface "ProbeGuard"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ProbeGuard" (exports "ProbeGuard")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (det-sel
                (guard (probe (ident "A"))
                  (seq (recv (ident "A") (ident "x")) (send (ident "R") (ident "x"))))
                (guard (probe (ident "B"))
                  (seq (recv (ident "B") (ident "x")) (send (ident "R") (ident "x")))))))))))))
