(cast3-file
  (interface "GhostInChp"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "GhostInChp" (exports "GhostInChp")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (ghost-var-decl "local_count" (integer #f #f () ())) (ghost-assign (id local_count) 0) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id local_count) (+ (id local_count) 1)) (send (id R) (id x))))))))))))
