(cast3-file
  (interface "IntSubrangeLegal"
    (type-def "small" (int-type (neg (int-lit 10)) (int-lit 10)))
    (type-def "large" (int-type (neg (int-lit 128)) (int-lit 127)))
    (type-opaque "T" (process-type
        (port "R" + (named-type "large")))))
  (module "IntSubrangeLegal" (exports "IntSubrangeLegal")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "small")) (var-decl "l" (named-type "large")) (assign (ident "s") (neg (int-lit 5))) (assign (ident "l") (ident "s")) (send (ident "R") (ident "l"))))))))
