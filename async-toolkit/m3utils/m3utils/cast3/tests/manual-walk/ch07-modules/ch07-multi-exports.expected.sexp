(cast3-file
  (interface "IfA"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (interface "IfB"
    (const-def VAL 42))
  (module "Multi" (exports "Multi")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) 0))))))
