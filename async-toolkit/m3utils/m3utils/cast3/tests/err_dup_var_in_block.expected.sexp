(cast3-file
  (interface "ErrDupVar"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrDupVar" (exports "ErrDupVar")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "x" (boolean #f)) (send (id R) 0))))))))
