(cast3-file
  (generic-interface "fp" (params (param-nat "mbits") (param-nat "ebits"))
    (const-def "TOTBITS" (+ (id mbits) (id ebits)))
    (const-def "BIAS" (- (** 2 (- (id ebits) 1)) 1))
    (const-def "MBITS" (id mbits))
    (type-def "fp_struct" (record-type
        (field "mantissa" (integer #f #f (id mbits) ()))
        (field "exponent" (integer #f #f (id ebits) ())))))
  (interface-inst "HalfFP" (instantiated-type (id fp) (actuals 10 5))
)
  (interface-inst "SingleFP" (instantiated-type (id fp) (actuals 23 8))
)
  (interface "HalfToSingle"
    (import (id HalfFP))
    (import (id SingleFP))
    (type-opaque "T" (process-type
        (port "L" - (member-access (id HalfFP) fp_struct))
        (port "R" + (member-access (id SingleFP) fp_struct)))))
  (module "HalfToSingle" (exports "HalfToSingle")
    (import (id HalfFP))
    (import (id SingleFP))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (member-access (id HalfFP) fp_struct)) (var-decl "y" (member-access (id SingleFP) fp_struct)) (do
          (sequence (recv (id L) (id x)) (assign (member-access (id y) mantissa) (<< (member-access (id x) mantissa) (- (member-access (id SingleFP) MBITS) (member-access (id HalfFP) MBITS)))) (assign (member-access (id y) exponent) (+ (member-access (id x) exponent) (- (member-access (id SingleFP) BIAS) (member-access (id HalfFP) BIAS)))) (send (id R) (id y)))))))))))
