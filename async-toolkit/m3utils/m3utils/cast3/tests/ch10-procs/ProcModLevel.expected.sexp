(cast3-file
  (interface "ProcModLevel"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcModLevel" (exports "ProcModLevel")
    (func-def bits_needed
      (formals (formal "n" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id bits_needed) (apply (id log2) (id n))))
    (const-def WIDTH (apply (id bits_needed) 256))
    (reveal (id T) (process
      (chp
        (send (id R) (id WIDTH)))))))
