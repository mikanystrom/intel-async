(cast3-file
  (interface "GhostOptionTest"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 32 ()))
        (port "R" + (integer #f #f 32 ()))))
    (ghost-var "pending" (option-type (integer #f #f 32 ()))))
  (module "GhostOptionTest" (exports "GhostOptionTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 32 ())) (sequence (ghost-var-decl "p" (option-type (integer #f #f 32 ()))) (chp-block (sequence (ghost-assign (id p) (none)) (do
          (sequence (recv (id L) (id x)) (ghost-assign (id p) (apply (id some) (id x))) (send (id R) (id x)) (ghost-assign (id p) (none))))))))))))))
