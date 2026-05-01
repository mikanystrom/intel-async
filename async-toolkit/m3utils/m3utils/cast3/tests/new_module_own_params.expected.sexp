(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Stage" (exports "Stage")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (do
          (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
  (module "FastStage" (exports (id Stage))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (do
          (sequence (recv (id L) (id x)) (send (id R) (+ (id x) (id K))))))))))))
