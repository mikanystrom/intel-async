(cast3-file
  (interface "ParLoopReduce"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded))
        (port "S" + (nat-unbounded)))))
  (module "ParLoopReduce" (exports "ParLoopReduce")
    (reveal "(ident "T")" (process
      (chp
        (par (send (ident "R") (reduce-add "i" (range (int-lit 0) (sub (int-lit 10) (int-lit 1))) (ident "i"))) (send (ident "S") (reduce-mul "i" (range (int-lit 1) (int-lit 5)) (ident "i")))))))))
