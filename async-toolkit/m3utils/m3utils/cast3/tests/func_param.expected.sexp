(cast3-file
  (generic-interface "Mapper"
    (params
      (param-nat "W")
      (param-function "F"
        (formals (formal "x" - (bits-type (ident "W"))))
        (bits-type (ident "W"))))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Mapper"
    (params
      (param-nat "W")
      (param-function "F"
        (formals (formal "x" - (bits-type (ident "W"))))
        (bits-type (ident "W"))))
    (exports "Mapper")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (bits-type (ident "W")))
            (recv (ident "L") (ident "x"))
            (send (ident "R") (call "F" (ident "x"))))))))))
