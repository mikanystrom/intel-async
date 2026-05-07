(cast3-file
  (interface "ProbeGuard"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 ()))
        (port "B" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "ProbeGuard" (exports "ProbeGuard")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (if
                ((probe (id A))
                  (sequence (recv (id A) (id x)) (send (id R) (id x))))
                ((probe (id B))
                  (sequence (recv (id B) (id x)) (send (id R) (id x))))))))))))
