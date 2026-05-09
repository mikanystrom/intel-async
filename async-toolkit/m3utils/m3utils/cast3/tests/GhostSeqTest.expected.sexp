(cast3-file
  (interface "GhostSeqTest"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var trace (seq-type (integer #f #f () ()))))
  (module "GhostSeqTest" (exports "GhostSeqTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (ghost-var-decl "t" (seq-type (integer #f #f () ()))) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id t) (apply (id append) (id t) (id x))) (send (id R) (id x))))))))))))
