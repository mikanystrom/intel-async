(cast3-file
  (interface "NatUnbounded"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NatUnbounded" (exports "NatUnbounded")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-unbounded)) (assign (ident "x") (int-lit 999999)) (send (ident "R") (mod (ident "x") (int-lit 256)))))))))
