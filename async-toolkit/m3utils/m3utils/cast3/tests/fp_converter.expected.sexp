(cast3-file
  (generic-interface "fp" (params (param-nat "mbits") (param-nat "ebits"))
    (const-def "TOTBITS" (add (ident "mbits") (ident "ebits")))
    (const-def "BIAS" (sub (exp (int-lit 2) (sub (ident "ebits") (int-lit 1))) (int-lit 1)))
    (const-def "MBITS" (ident "mbits"))
    (type-def "fp_struct"
      (record-type
        (field "mantissa" (bits-type (ident "mbits")))
        (field "exponent" (bits-type (ident "ebits"))))))
  (interface-inst "HalfFP" "fp" (actuals (int-lit 10) (int-lit 5)))
  (interface-inst "SingleFP" "fp" (actuals (int-lit 23) (int-lit 8)))
  (interface "HalfToSingle"
    (import "HalfFP")
    (import "SingleFP")
    (type-opaque "T"
      (process-type
        (port "L" - (qualified-type "HalfFP" "fp_struct"))
        (port "R" + (qualified-type "SingleFP" "fp_struct")))))
  (module "HalfToSingle" (exports "HalfToSingle")
    (import "HalfFP")
    (import "SingleFP")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "x" (qualified-type "HalfFP" "fp_struct"))
          (var-decl "y" (qualified-type "SingleFP" "fp_struct"))
          (loop
            (seq
              (recv (ident "L") (ident "x"))
              (assign
                (field-access (ident "y") "mantissa")
                (lshift
                  (field-access (ident "x") "mantissa")
                  (sub (qualified "SingleFP" "MBITS") (qualified "HalfFP" "MBITS"))))
              (assign
                (field-access (ident "y") "exponent")
                (add
                  (field-access (ident "x") "exponent")
                  (sub (qualified "SingleFP" "BIAS") (qualified "HalfFP" "BIAS"))))
              (send (ident "R") (ident "y"))))))))))
