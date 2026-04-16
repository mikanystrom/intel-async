(cast3-file
  (generic-interface "S11GenericModule" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W"))))))
  (generic-module "S11GenericModule" (params (param-nat "W")) (exports "S11GenericModule")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (ident "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
