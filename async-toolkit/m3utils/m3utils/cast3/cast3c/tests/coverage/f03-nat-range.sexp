(cast3-file
  (interface "F03NatRange"
    (type-opaque "T" (process-type
        (port "R" + (nat-type (int-lit 0) (int-lit 99))))))
  (module "F03NatRange" (exports "F03NatRange")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 99))) (assign (ident "x") (int-lit 42)) (send (ident "R") (ident "x"))))))))
