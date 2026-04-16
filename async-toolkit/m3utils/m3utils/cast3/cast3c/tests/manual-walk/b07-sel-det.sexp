(cast3-file
  (interface "B07SelDet"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B07SelDet" (exports "B07SelDet")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (det-sel
                (guard (gt (ident "x") (int-lit 0))
                  (send (ident "R") (ident "x")))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))
