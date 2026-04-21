(cast3-file
  (interface "SelNondet"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SelNondet" (exports "SelNondet")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (sel
                (guard (bool-lit #t)
                  (send (ident "R") (int-lit 1)))
                (guard (bit-not (bool-lit #t))
                  (send (ident "R") (int-lit 2)))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))))
