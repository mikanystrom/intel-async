(cast3-file
  (interface "TaskProbeNondet"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "TaskProbeNondet" (exports "TaskProbeNondet")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (nondet-if
                ((probe (id A))
                  (sequence (recv (id A) (id x)) (send (id R) (id x))))
                ((probe (id B))
                  (sequence (recv (id B) (id x)) (send (id R) (id x))))))))))))
