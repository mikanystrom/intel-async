(cast3-file
  (interface "Cell"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "Cell" (exports "Cell")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))
  (interface "Top"
    (type-opaque "U" (process-type
        (port "c" - (id Cell))))))
