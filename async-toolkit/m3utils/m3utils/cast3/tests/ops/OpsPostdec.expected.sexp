(cast3-file
  (interface "OpsPostdec"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "OpsPostdec" (exports "OpsPostdec")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id x) 100) (post-dec (id x)) (post-dec (id x)) (send (id R) (id x)))))))))
