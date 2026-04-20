(cast3-file
  (interface "StressBitsNarrow"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "StressBitsNarrow" (exports "StressBitsNarrow")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "wide" (bits-type (int-lit 16))) (var-decl "narrow" (bits-type (int-lit 8))) (seq (assign (ident "wide") (int-lit 1000)) (assign (ident "narrow") (ident "wide")) (send (ident "R") (ident "narrow"))))))))))
