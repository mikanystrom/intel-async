(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Stage" (exports "Stage")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (ident "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
