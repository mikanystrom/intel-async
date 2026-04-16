(cast3-file
  (interface "B01Send"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B01Send" (exports "B01Send")
    (reveal "T" (process
      (chp
        (send (ident "R") (int-lit 42)))))))
