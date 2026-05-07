(cast3-file
  (interface "ScopeGuard"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "ScopeGuard" (exports "ScopeGuard")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (if
                (#t
                  (sequence (var1 (decl1 (id tmp) (integer #f #f 8 ()) none)) (sequence (assign (id tmp) (id x)) (send (id R) (id tmp)))))
                (else
                  (send (id R) (id x)))))))))))
