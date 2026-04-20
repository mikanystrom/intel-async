(cast3-file
  (interface "IntSubrangeLegal"
    (type-def "small" (int-type (neg (int-lit 10)) (int-lit 10)))
    (type-def "large" (int-type (neg (int-lit 128)) (int-lit 127)))
    (type-opaque "T" (process-type
        (port "R" + (ident "large")))))
  (module "IntSubrangeLegal" (exports "IntSubrangeLegal")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "s" (ident "small")) (var-decl "l" (ident "large")) (seq (assign (ident "s") (neg (int-lit 5))) (assign (ident "l") (ident "s")) (send (ident "R") (ident "l"))))))))))
