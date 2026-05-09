(cast3-file
  (interface "ProcessAllBlocks"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessAllBlocks" (exports "ProcessAllBlocks")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x)))))))       (subcells
)       (prs )       (env (named-env test1       (chp
        (sequence (send (id L) 42) (recv-discard (id R))))))))))
