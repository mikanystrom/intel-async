(cast3-file
  (interface "GhostVar"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var total (integer #f #f () ())))
  (module "GhostVar" (exports "GhostVar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (ghost-assign (id total) 0) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id total) (+ (id total) (id x))) (send (id R) (id x))))))))))))
