(cast3-file
  (interface "InferFromFunc"
    (func-forward "is_positive"
      (formals (formal "x" - (integer #f #f () ())))
      (boolean #f))
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "InferFromFunc" (exports "InferFromFunc")
    (func-def "is_positive"
      (formals (formal "x" - (integer #f #f () ())))
      (boolean #f)
      (if
                ((> (id x) 0)
                  (assign (id is_positive) #t))
                (else
                  (assign (id is_positive) #f))))
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id result) (boolean #f) none)) (sequence (assign (id result) (apply (id is_positive) 42)) (if
                ((== (id result) #t)
                  (send (id R) 1))
                (else
                  (send (id R) 0))))))))))
