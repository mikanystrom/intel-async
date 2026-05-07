(cast3-file
  (interface "InferFromBool"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "InferFromBool" (exports "InferFromBool")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (boolean #f) none)) (sequence (assign (id x) #t) (if
                ((== (id x) #t)
                  (send (id R) 1))
                (else
                  (send (id R) 0))))))))))
