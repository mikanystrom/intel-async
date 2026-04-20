(cast3-file
  (interface "NatSubrangeLegal"
    (type-def "narrow" (nat-type (int-lit 0) (int-lit 99)))
    (type-def "wide" (nat-type (int-lit 0) (int-lit 255)))
    (type-opaque "T" (process-type
        (port "R" + (ident "wide")))))
  (module "NatSubrangeLegal" (exports "NatSubrangeLegal")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "n" (ident "narrow")) (var-decl "w" (ident "wide")) (seq (assign (ident "n") (int-lit 50)) (assign (ident "w") (ident "n")) (send (ident "R") (ident "w"))))))))))
