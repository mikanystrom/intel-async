(cast3-file
  (generic-interface "GenMod" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "GenMod" (params (param-nat "W")) (exports "GenMod")
    (reveal "T" (process
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))
      (chp
        (loop
          (seq (var-decl "x" (bits-type (ident "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
