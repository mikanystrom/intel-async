(cast3-file
  (interface "GhostSeqTest"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255)))))
    (ghost-var "trace" (seq-type (integer #f #f () ()))))
  (module "GhostSeqTest" (exports "GhostSeqTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (ghost-var-decl "t" (seq-type (integer #f #f () ()))) (chp-block (do
          (sequence (recv (id L) (id x)) (ghost-assign (id t) (apply (id append) (id t) (id x))) (send (id R) (id x)))))))))))))
