(cast3-file
  (interface "TypeOps"
    (type-def state (enum-type idle running done))
    (type-def byte (integer #f #f 8 ()))
    (type-opaque T (process-type
        (port R + (id byte)))))
  (module "TypeOps" (exports "TypeOps")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (id state) none)) (sequence (assign (id s) (first (id state))) (assign (id s) (apply (id succ) (id s))) (send (id R) (+ (apply (id ord) (id s)) (bitsize (id byte)))))))))))
