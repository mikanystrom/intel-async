(cast3-file
  (interface "ShortCircuitAnd"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ShortCircuitAnd" (exports "ShortCircuitAnd")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "b2i" (&& (bool-lit #f) (gt (ident "x") (int-lit 0)))))))))))))
