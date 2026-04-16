(cast3-file
  (interface "ParLoop"
    (type-opaque "T" (process-type)))
  (module "ParLoop" (exports "ParLoop")
    (reveal "T" (process
      (chp
        (elab-par-loop "i" (range (int-lit 0) (int-lit 2)) (print (ident "i"))))))))
