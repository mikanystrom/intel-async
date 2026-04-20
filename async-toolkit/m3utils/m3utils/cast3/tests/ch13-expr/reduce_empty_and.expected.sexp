(cast3-file
  (interface "ReduceEmptyAnd"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceEmptyAnd" (exports "ReduceEmptyAnd")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (reduce-and "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i")))))))))
