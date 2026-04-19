(cast3-file
  (interface "ShortCircuitAnd"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ShortCircuitAnd" (exports "ShortCircuitAnd")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (send (ident "R") (b2i (&& (bool-lit #f) (gt (ident "x") (int-lit 0)))))))))))))
