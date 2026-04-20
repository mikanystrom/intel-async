(cast3-file
  (interface "ReduceSeq"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceSeq" (exports "ReduceSeq")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (assign (ident "x") (int-lit 0)) (elab-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (assign (ident "x") (add (ident "x") (int-lit 1)))) (send (ident "R") (ident "x"))))))))))
