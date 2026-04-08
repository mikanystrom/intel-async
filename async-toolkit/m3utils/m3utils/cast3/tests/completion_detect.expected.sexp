(cast3-file
  (generic-interface "Completion" (params (param-nat "N"))
    (type-opaque "T"
      (process-type
        (port "D" - (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (bool-type)))
        (port "Done" + (bool-type)))))
  (generic-module "Completion" (params (param-nat "N")) (exports "Completion")
    (reveal "T" (process
      (prs "<& i : N : D[i] > -> Done+\n<| i : N : ~D[i] > -> Done-")))))
