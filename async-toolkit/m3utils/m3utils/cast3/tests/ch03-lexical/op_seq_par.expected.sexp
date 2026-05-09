(cast3-file
  (interface "OpSeqPar"
    (type-opaque T (process-type
        (port L1 - (integer #f #f 8 (0 255)))
        (port L2 - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "OpSeqPar" (exports "OpSeqPar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (sequence (parallel (recv (id L1) (id a)) (recv (id L2) (id b))) (send (id R) (+ (id a) (id b))))))))))
