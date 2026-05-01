(cast3-file
  (interface "ProbeGuard"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ProbeGuard" (exports "ProbeGuard")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (do
          (nondet-if
                (guard (probe (& (id A) (probe (id B))))
                  (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b))) (send (id R) (+ (id a) (id b)))))
                (guard (probe (& (id A) (not (probe (id B)))))
                  (sequence (recv (id A) (id a)) (send (id R) (id a))))
                (guard (not (probe (& (id A) (probe (id B)))))
                  (sequence (recv (id B) (id b)) (send (id R) (id b)))))))))))))
