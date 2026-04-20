(cast3-file
  (interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Stage" (exports "Stage")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
