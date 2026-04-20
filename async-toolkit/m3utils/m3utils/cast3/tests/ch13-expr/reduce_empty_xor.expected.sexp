(cast3-file
  (interface "ReduceEmptyXor"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceEmptyXor" (exports "ReduceEmptyXor")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (reduce-xor "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i")))))))))
