(cast3-file
  (interface "CountedLoopRange"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "CountedLoopRange" (exports "CountedLoopRange")
    (reveal "T" (process
      (chp
        (seq (var-decl "sum" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "sum") (int-lit 0)) (elab-loop "i" (range (int-lit 2) (int-lit 5)) (assign (ident "sum") (add (ident "sum") (int-lit 1)))) (send (ident "R") (ident "sum"))))))))))
