(cast3-file
  (interface "Completion" (params (param-nat "N"))
    (type-opaque "T" (process-type
        (port "D" - (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (bool-type)))
        (port "Done" + (bool-type)))))
  (module "Completion" (exports "Completion")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (prs "<& i : N : D[i] > -> Done+
<| i : N : ~D[i] > -> Done-")))))
=======
    (reveal (ident "T") (process
      (prs "( & i : N : D[i] ) -> Done+ ( | i : N : ~D[i] ) -> Done-")))))
>>>>>>> origin/csp-decomposition
