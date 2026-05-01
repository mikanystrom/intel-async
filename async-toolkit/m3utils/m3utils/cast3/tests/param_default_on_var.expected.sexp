(cast3-file
  (interface "ParamDefaultOnVar"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ParamDefaultOnVar" (exports "ParamDefaultOnVar")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (chp-proc-def "fill" (formals (formal "x" + (integer #f #f 8 (0 255)))) (void-type) (assign (id x) 99))
        (chp-block (sequence (var-decl "v" (integer #f #f 8 (0 255))) (sequence (apply (id fill) (id v)) (send (id R) (id v))))))))))
