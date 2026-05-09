(cast3-file
  (interface "ArrayAccess"
    (type-opaque T (process-type
        (port L - (integer #f #f 3 (0 7)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ArrayAccess" (exports "ArrayAccess")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id table) (array-type (subrange-type 0 7) (integer #f #f 8 (0 255))) none)) (var1 (decl1 (id idx) (integer #f #f 3 (0 7)) none)) (sequence (sequential-loop i (range 0 (- 8 1)) (assign (array-access (id table) (id i)) (* (id i) 10))) (do
          (#t (sequence (recv (id L) (id idx)) (send (id R) (array-access (id table) (id idx)))))))))))))
