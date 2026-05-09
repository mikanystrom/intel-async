(cast3-file
  (interface "BoolLiterals"
    (type-opaque T (process-type
        (port L - (boolean #f))
        (port R + (boolean #f)))))
  (module "BoolLiterals" (exports "BoolLiterals")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id b) (boolean #f) none)) (sequence (assign (id a) #t) (assign (id b) #f) (send (id R) (id a)))))))))
