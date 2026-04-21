(cast3-file
  (interface "Saturate" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (nat-type (int-lit 0) (sub (exp (int-lit 2) (ident "W")) (int-lit 1))))
        (port "R" + (nat-type (int-lit 0) (sub (exp (int-lit 2) (ident "W")) (int-lit 1)))))))
  (module "Saturate" (exports "Saturate")
    (const-def "MAX" (sub (exp (int-lit 2) (ident "W")) (int-lit 1)))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-type (int-lit 0) (ident "MAX"))) (loop
          (seq (recv (ident "L") (ident "x")) (sel
                (guard (ge (ident "x") (ident "MAX"))
                  (send (ident "R") (ident "MAX")))
                (guard (lt (ident "x") (ident "MAX"))
                  (send (ident "R") (add (ident "x") (int-lit 1)))))))))))))
  (derived-interface "Sat8" (instantiated-type (ident "Saturate") (actuals (int-lit 8)))
)
  (derived-interface "Sat16" (instantiated-type (ident "Saturate") (actuals (int-lit 16)))
))
