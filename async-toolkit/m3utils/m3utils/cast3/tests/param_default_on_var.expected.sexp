(cast3-file
  (interface "ParamDefaultOnVar"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ParamDefaultOnVar" (exports "ParamDefaultOnVar")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (chp-proc-def fill (formals (formal "x" + (integer #f #f 8 (0 255)))) (void-type) (assign (id x) 99))
        (sequence (var1 (decl1 (id v) (integer #f #f 8 (0 255)) none)) (sequence (apply (id fill) (id v)) (send (id R) (id v)))))))))
