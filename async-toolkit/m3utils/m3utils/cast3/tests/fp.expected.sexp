(cast3-file
  (generic-interface "fp" (params (param-nat "mbits") (param-nat "ebits"))
    (const-def "TOTBITS" (add (ident "mbits") (ident "ebits")))
    (const-def "BIAS" (sub (exp (int-lit 2) (sub (ident "ebits") (int-lit 1))) (int-lit 1)))
    (const-def "MBITS" (ident "mbits"))
    (type-def "fp_struct" (record-type
        (field "mantissa" (bits-type (ident "mbits")))
        (field "exponent" (bits-type (ident "ebits"))))))
  (interface-inst "HalfFP" (instantiated-type (ident "fp") (actuals (int-lit 10) (int-lit 5)))
)
  (interface-inst "SingleFP" (instantiated-type (ident "fp") (actuals (int-lit 23) (int-lit 8)))
)
  (interface "HalfToSingle"
    (import (ident "HalfFP"))
    (import (ident "SingleFP"))
    (type-opaque "T" (process-type
        (port "L" - (field-access (ident "HalfFP") "fp_struct"))
        (port "R" + (field-access (ident "SingleFP") "fp_struct")))))
  (module "HalfToSingle" (exports "HalfToSingle")
    (import (ident "HalfFP"))
    (import (ident "SingleFP"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (field-access (ident "HalfFP") "fp_struct")) (var-decl "y" (field-access (ident "SingleFP") "fp_struct")) (loop
          (seq (recv (ident "L") (ident "x")) (assign (field-access (ident "y") "mantissa") (lshift (field-access (ident "x") "mantissa") (sub (field-access (ident "SingleFP") "MBITS") (field-access (ident "HalfFP") "MBITS")))) (assign (field-access (ident "y") "exponent") (add (field-access (ident "x") "exponent") (sub (field-access (ident "SingleFP") "BIAS") (field-access (ident "HalfFP") "BIAS")))) (send (ident "R") (ident "y")))))))))))
