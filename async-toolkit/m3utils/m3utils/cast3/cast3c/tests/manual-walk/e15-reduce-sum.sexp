(cast3-file
  (interface "E15ReduceSum"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "E15ReduceSum" (exports "E15ReduceSum")
    (reveal "T" (process
      (chp
        (send (ident "R") (reduce-add "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (ident "i"))))))))
