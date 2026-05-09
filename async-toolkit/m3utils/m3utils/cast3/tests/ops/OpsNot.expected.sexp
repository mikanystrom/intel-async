(cast3-file
  (interface "OpsNot"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsNot" (exports "OpsNot")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id r) (boolean #f) none)) (sequence (assign (id a) #t) (assign (id r) (not (id a))) (assign (id r) (not (not (id a)))) (assign (id r) (not #t)) (assign (id r) (not #f)) (send (id R) (id r)))))))))
