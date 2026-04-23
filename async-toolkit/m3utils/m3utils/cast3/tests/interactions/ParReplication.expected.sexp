(cast3-file
  (interface "ParReplication"
    (type-opaque "T" (process-type
        (port "R" + (array-type (subrange-type (int-lit 0) (int-lit 3)) (port-type (nat-sugar-type (int-lit 8))))))))
  (module "ParReplication" (exports "ParReplication")
    (reveal (ident "T") (process
      (chp
        (elab-par-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (send (array-access (ident "R") (ident "i")) (ident "i"))))))))
