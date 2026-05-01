(cast3-file
  (interface "PortArrayTest"
    (type-opaque "T" (process-type
        (port "L" - (array-type (subrange-type 0 3) (integer #f #f 8 ())))
        (port "R" + (array-type (subrange-type 0 3) (integer #f #f 8 ()))))))
  (module "PortArrayTest" (exports "PortArrayTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (sequence (recv (array-access (id L) 0) (id x)) (send (array-access (id R) 0) (id x)) (recv (array-access (id L) 1) (id x)) (send (array-access (id R) 1) (id x)) (recv (array-access (id L) 2) (id x)) (send (array-access (id R) 2) (id x)) (recv (array-access (id L) 3) (id x)) (send (array-access (id R) 3) (id x))))))))))
