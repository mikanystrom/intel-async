(cast3-file
  (interface "UnitChannel"
    (type-opaque "T" (process-type
        (port "Trigger" - (bool-type))
        (port "Ack" + (bool-type)))))
  (module "UnitChannel" (exports "UnitChannel")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "t" (bool-type)) (loop
          (seq (recv (ident "Trigger") (ident "t")) (send (ident "Ack") (bool-lit #t)))))))))))
