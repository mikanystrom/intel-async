(cast3-file
  (interface "EnumBuiltins"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "EnumBuiltins" (exports "EnumBuiltins")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (sequence (assign (id c) (first (id color))) (send (id R) (apply (id ord) (id c))) (assign (id c) (apply (id succ) (id c))) (send (id R) (apply (id ord) (id c))) (assign (id c) (last (id color))) (send (id R) (apply (id ord) (id c))) (assign (id c) (apply (id pred) (id c))) (send (id R) (apply (id ord) (id c))) (assign (id c) (val 2 (id color))) (send (id R) (apply (id ord) (id c))))))))))
