(cast3-file
  (interface "SharedArray"
    (type-opaque T (process-type
        (port lookup - (array-type (subrange-type 0 15) (shared-type (integer #f #f 8 ()))))
        (port L - (integer #f #f 4 (0 15)))
        (port R + (integer #f #f 8 ())))))
  (module "SharedArray" (exports "SharedArray")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id idx) (integer #f #f 4 (0 15)) none)) (do
          (#t (sequence (recv (id L) (id idx)) (send (id R) (array-access (id lookup) (id idx))))))))))))
