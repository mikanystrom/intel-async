(cast3-file
  (interface "A"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (interface "B"
    (type-opaque "S" (process-type
        (port "X" - (integer #f #f 8 (0 255))))))
  (module "Impl" (exports (id B))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
