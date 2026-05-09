(cast3-file
  (interface "SuccPred"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "SuccPred" (exports "SuccPred")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (sequence (assign (id c) (first (id color))) (assign (id c) (apply (id succ) (id c))) (assign (id c) (apply (id succ) (id c))) (assign (id c) (apply (id pred) (id c))) (send (id R) (apply (id ord) (id c))))))))))
