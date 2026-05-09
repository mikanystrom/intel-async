(cast3-file
  (interface "Config"
    (type-opaque T (process-type
        (strap-port cfg - (integer #f #f 8 (0 255))))))
  (interface "Worker"
    (type-opaque T (process-type
        (strap-port cfg - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "Config" (exports "Config")
    (reveal (id T) (process
      (chp
        (assign (id cfg) 42)))))
  (module "Worker" (exports "Worker")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) (id cfg)) (eval (apply (id assert) (== (id x) 42) "shared var should be 42")) (eval (apply (id print) (id x))) (send (id R) (id x)))))))))
