(cast3-file
  (interface "NatDefaultInit"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NatDefaultInit" (exports "NatDefaultInit")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (send (ident "R") (ident "x")))))))))
