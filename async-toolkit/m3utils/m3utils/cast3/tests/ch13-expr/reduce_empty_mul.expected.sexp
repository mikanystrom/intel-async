(cast3-file
  (interface "ReduceEmptyMul"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceEmptyMul" (exports "ReduceEmptyMul")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (reduce-mul "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i")))))))))
