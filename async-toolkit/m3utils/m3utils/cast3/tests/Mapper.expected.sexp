(cast3-file
  (generic-interface "Mapper" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Mapper" (exports "Mapper")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
