(cast3-file
  (interface "ProcParenBody"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcParenBody" (exports "ProcParenBody")
    (func-def triple
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id triple) (* (id x) 3)))
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id triple) 7)))))))
