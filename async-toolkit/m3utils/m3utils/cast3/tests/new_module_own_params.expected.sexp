(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Stage" (exports "Stage")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
  (module "FastStage" (exports (ident "Stage"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (ident "K"))))))))))))
