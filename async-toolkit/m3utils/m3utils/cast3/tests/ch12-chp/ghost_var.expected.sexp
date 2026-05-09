(cast3-file
  (interface "GhostVar"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "GhostVar" (exports "GhostVar")
    (reveal (id T) (process
      (chp
        (sequence (ghost-var-decl "count" (integer #f #f () ())) (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (ghost-assign (id count) 0) (recv (id L) (id x)) (ghost-assign (id count) 1) (send (id R) (id x))))))))))
