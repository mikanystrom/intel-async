(cast3-file
  (interface "GhostDataFlow"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var shadow (integer #f #f () ())))
  (module "GhostDataFlow" (exports "GhostDataFlow")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id shadow) (id x)) (send (id R) (id x)))))))))))
