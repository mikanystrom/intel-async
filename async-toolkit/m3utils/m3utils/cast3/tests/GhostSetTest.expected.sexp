(cast3-file
  (interface "GhostSetTest"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 5 (0 31)))
        (port "R" + (integer #f #f 5 (0 31)))))
    (ghost-var "pending" (set-type (integer #f #f 5 (0 31)))))
  (module "GhostSetTest" (exports "GhostSetTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 5 (0 31))) (sequence (ghost-var-decl "p" (set-type (integer #f #f 5 (0 31)))) (chp-block (do
          (sequence (recv (id L) (id x)) (ghost-assign (id p) (apply (id set_insert) (id p) (id x))) (send (id R) (id x)) (ghost-assign (id p) (apply (id set_remove) (id p) (id x))))))))))))))
