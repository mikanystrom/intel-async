(cast3-file
  (interface "ReduceEmptyAdd"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceEmptyAdd" (exports "ReduceEmptyAdd")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (reduce-add "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i")))))))))
