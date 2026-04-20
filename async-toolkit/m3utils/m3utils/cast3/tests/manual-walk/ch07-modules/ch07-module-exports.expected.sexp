(cast3-file
  (interface "ModExports"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ModExports" (exports "ModExports")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (int-lit 42)))))))
