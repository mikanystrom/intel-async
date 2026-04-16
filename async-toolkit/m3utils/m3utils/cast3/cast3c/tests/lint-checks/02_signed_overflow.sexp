(cast3-file
  (interface "SignedOver"
    (type-opaque "T" (process-type
        (port "R" + (sbits-type (int-lit 8))))))
  (module "SignedOver" (exports "SignedOver")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "a" (sbits-type (int-lit 8)) (int-lit 200)) (var-decl-init "b" (sbits-type (int-lit 8)) (sub (int-lit 0) (int-lit 200))) (var-decl-init "c" (sbits-type (int-lit 8)) (int-lit 100)) (var-decl "d" (int-type (neg (int-lit 50)) (int-lit 50))) (assign (ident "d") (int-lit 100)) (assign (ident "d") (sub (int-lit 0) (int-lit 60))) (assign (ident "d") (int-lit 25)) (send (ident "R") (ident "a"))))))))
