(cast3-file
  (generic-interface "GenMod" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "GenMod" (exports "GenMod")
    (reveal (ident "T") (process
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
