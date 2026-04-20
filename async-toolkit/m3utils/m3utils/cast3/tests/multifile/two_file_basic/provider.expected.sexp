(cast3-file
  (interface "Provider"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "Provider" (exports "Provider")
    (reveal "(ident "T")" (process
      (chp
        (send (ident "Out") (int-lit 42)))))))
