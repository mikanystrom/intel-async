(cast3-file
  (interface "T05IntSubrange"
    (type-opaque "T" (process-type
        (port "R" + (int-type (neg (int-lit 50)) (int-lit 50))))))
  (module "T05IntSubrange" (exports "T05IntSubrange")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (int-type (neg (int-lit 50)) (int-lit 50))) (assign (ident "x") (int-lit 0)) (send (ident "R") (ident "x"))))))))
