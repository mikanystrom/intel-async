(cast3-file
  (interface "OpsPostinc"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "OpsPostinc" (exports "OpsPostinc")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id x) 5) (post-inc (id x)) (post-inc (id x)) (send (id R) (id x)))))))))
