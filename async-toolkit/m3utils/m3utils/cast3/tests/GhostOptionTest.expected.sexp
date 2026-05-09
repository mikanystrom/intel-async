(cast3-file
  (interface "GhostOptionTest"
    (type-opaque T (process-type
        (port L - (integer #f #f 32 ()))
        (port R + (integer #f #f 32 ()))))
    (ghost-var pending (option-type (integer #f #f 32 ()))))
  (module "GhostOptionTest" (exports "GhostOptionTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 32 ()) none)) (sequence (ghost-var-decl "p" (option-type (integer #f #f 32 ()))) (sequence (ghost-assign (id p) (none)) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id p) (apply (id some) (id x))) (send (id R) (id x)) (ghost-assign (id p) (none)))))))))))))
