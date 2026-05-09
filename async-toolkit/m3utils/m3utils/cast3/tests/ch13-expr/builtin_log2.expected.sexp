(cast3-file
  (interface "BuiltinLog2"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BuiltinLog2" (exports "BuiltinLog2")
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id log2) 256)))))))
