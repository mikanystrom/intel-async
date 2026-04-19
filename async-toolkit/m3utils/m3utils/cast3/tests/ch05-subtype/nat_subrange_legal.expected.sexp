(cast3-file
  (interface "NatSubrangeLegal"
    (type-def "narrow" (nat-type (int-lit 0) (int-lit 99)))
    (type-def "wide" (nat-type (int-lit 0) (int-lit 255)))
    (type-opaque "T" (process-type
        (port "R" + (named-type "wide")))))
  (module "NatSubrangeLegal" (exports "NatSubrangeLegal")
    (reveal "T" (process
      (chp
        (seq (var-decl "n" (named-type "narrow")) (var-decl "w" (named-type "wide")) (assign (ident "n") (int-lit 50)) (assign (ident "w") (ident "n")) (send (ident "R") (ident "w"))))))))
