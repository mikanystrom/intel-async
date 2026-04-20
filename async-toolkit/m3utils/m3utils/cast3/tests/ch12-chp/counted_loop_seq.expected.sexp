(cast3-file
  (interface "CountedLoopSeq"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "CountedLoopSeq" (exports "CountedLoopSeq")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "sum" (bits-type (int-lit 8))) (seq (assign (ident "sum") (int-lit 0)) (elab-loop "i" (range (int-lit 0) (sub (int-lit 8) (int-lit 1))) (assign (ident "sum") (add (ident "sum") (int-lit 1)))) (send (ident "R") (ident "sum"))))))))))
