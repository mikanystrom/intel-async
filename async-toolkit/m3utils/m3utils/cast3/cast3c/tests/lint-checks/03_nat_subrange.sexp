(cast3-file
  (interface "NatRange"
    (type-opaque "T" (process-type
        (port "R" + (nat-type (int-lit 10) (int-lit 99))))))
  (module "NatRange" (exports "NatRange")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "x" (nat-type (int-lit 10) (int-lit 99)) (int-lit 5)) (var-decl-init "y" (nat-type (int-lit 10) (int-lit 99)) (int-lit 200)) (var-decl-init "z" (nat-type (int-lit 10) (int-lit 99)) (int-lit 50)) (assign (ident "x") (int-lit 200)) (assign (ident "x") (int-lit 50)) (send (ident "R") (ident "x"))))))))
