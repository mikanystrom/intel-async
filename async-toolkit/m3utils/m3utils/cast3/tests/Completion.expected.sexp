(cast3-file
  (generic-interface "Completion" (params (param-nat "N"))
    (type-opaque "T" (process-type
        (port "D" - (array-type (subrange-type 0 (- (id N) 1)) (boolean #f)))
        (port "Done" + (boolean #f)))))
  (module "Completion" (exports "Completion")
    (reveal (id T) (process
      (prs "( & i : N : D[i] ) -> Done+ ( | i : N : ~D[i] ) -> Done-")))))
