(cast3-file
  (interface "SelElseOnly"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SelElseOnly" (exports "SelElseOnly")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (gt (ident "x") (int-lit 100))
                  (send (ident "R") (int-lit 100)))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))
