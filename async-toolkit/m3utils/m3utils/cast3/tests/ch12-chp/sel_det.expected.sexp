(cast3-file
  (interface "SelDet"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SelDet" (exports "SelDet")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (eq (ident "x") (int-lit 0))
                  (send (ident "R") (int-lit 0)))
                (guard (eq (ident "x") (int-lit 1))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))
