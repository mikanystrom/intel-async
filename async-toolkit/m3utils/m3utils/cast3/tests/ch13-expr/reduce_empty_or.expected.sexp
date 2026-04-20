(cast3-file
  (interface "ReduceEmptyOr"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceEmptyOr" (exports "ReduceEmptyOr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (reduce-or "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i")))))))))
