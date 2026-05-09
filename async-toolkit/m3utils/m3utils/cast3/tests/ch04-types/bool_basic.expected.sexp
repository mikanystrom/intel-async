(cast3-file
  (interface "BoolBasic"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "BoolBasic" (exports "BoolBasic")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id b) (boolean #f) none)) (sequence (assign (id a) #t) (assign (id b) #f) (send (id R) (& (id a) (id b))) (send (id R) (| (id a) (id b))) (send (id R) (^ (id a) (id b))) (send (id R) (not (id a))))))))))
