(cast3-file
  (interface "SelNested"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SelNested" (exports "SelNested")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (gt (ident "x") (int-lit 10))
                  (det-sel
                (guard (gt (ident "x") (int-lit 20))
                  (send (ident "R") (int-lit 2)))
                (else-guard
                  (send (ident "R") (int-lit 1)))))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))))
