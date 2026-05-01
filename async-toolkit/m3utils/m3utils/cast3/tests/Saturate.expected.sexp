(cast3-file
  (generic-interface "Saturate" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f () (0 (- (** 2 (id W)) 1))))
        (port "R" + (integer #f #f () (0 (- (** 2 (id W)) 1)))))))
  (module "Saturate" (exports "Saturate")
    (const-def "MAX" (- (** 2 (id W)) 1))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f () (0 (id MAX)))) (do
          (sequence (recv (id L) (id x)) (nondet-if
                (guard (>= (id x) (id MAX))
                  (send (id R) (id MAX)))
                (guard (< (id x) (id MAX))
                  (send (id R) (+ (id x) 1))))))))))))
  (interface-inst "Sat8" (instantiated-type (id Saturate) (actuals 8))
)
  (interface-inst "Sat16" (instantiated-type (id Saturate) (actuals 16))
))
