(cast3-file
  (interface "GhostSetNat"
    (type-opaque T (process-type
        (port L - (integer #f #f 5 (0 31)))
        (port R + (integer #f #f 5 (0 31)))))
    (ghost-var seen (set-type (integer #f #f 5 (0 31)))))
  (module "GhostSetNat" (exports "GhostSetNat")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 5 (0 31)) none)) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id seen) (apply (id set_insert) (id seen) (id x))) (send (id R) (id x)))))))))))
