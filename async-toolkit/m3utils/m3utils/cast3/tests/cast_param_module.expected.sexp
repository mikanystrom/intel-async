(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Stage" (exports "Stage")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
