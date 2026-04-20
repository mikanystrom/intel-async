(cast3-file
  (interface "Provider"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "Provider" (exports "Provider")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "Out") (int-lit 42)))))))
