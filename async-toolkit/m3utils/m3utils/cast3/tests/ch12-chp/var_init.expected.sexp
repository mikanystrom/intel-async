(cast3-file
  (interface "VarInit"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "VarInit" (exports "VarInit")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "count" (nat-type (int-lit 0) (int-lit 99)) (int-lit 0)) (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
