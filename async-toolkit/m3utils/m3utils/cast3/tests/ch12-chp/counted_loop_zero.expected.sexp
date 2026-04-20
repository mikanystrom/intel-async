(cast3-file
  (interface "CountedLoopZero"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "CountedLoopZero" (exports "CountedLoopZero")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "sum" (bits-type (int-lit 8))) (seq (assign (ident "sum") (int-lit 42)) (elab-loop "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (assign (ident "sum") (int-lit 0))) (send (ident "R") (ident "sum"))))))))))
