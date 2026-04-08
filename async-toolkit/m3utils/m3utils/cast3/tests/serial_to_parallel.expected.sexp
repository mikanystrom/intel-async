(cast3-file
  (generic-interface "Serializer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "Par" - (bits-type (ident "W")))
        (port "Ser" + (bits-type (ident "W"))))))
  (generic-module "Serializer" (params (param-nat "W")) (exports "Serializer")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "d0" (bits-type (ident "W"))) (var-decl "d1" (bits-type (ident "W"))) (recv (ident "Par") (ident "d0")) (recv (ident "Par") (ident "d1")) (send (ident "Ser") (ident "d0")) (send (ident "Ser") (ident "d1"))))))))
  (generic-interface "Deserializer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "Ser" - (bits-type (ident "W")))
        (port "Par" + (bits-type (ident "W"))))))
  (generic-module "Deserializer" (params (param-nat "W")) (exports "Deserializer")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "d0" (bits-type (ident "W"))) (var-decl "d1" (bits-type (ident "W"))) (recv (ident "Ser") (ident "d0")) (recv (ident "Ser") (ident "d1")) (send (ident "Par") (ident "d0")) (send (ident "Par") (ident "d1"))))))))
  (interface "SerDesLink"
    (type-opaque "T" (process-type
        (port "TxIn" - (bits-type (int-lit 8)))
        (port "RxOut" + (bits-type (int-lit 8))))))
  (module "SerDesLink" (exports "SerDesLink")
    (import "Serializer")
    (import "Deserializer")
    (reveal "T" (process
      (subcells
        (chan-decl "link" (channel-type (bits-type (int-lit 8))))
        (instance "tx"
          (qualified-type "Serializer" "T")
          (actuals (int-lit 8))
          (bindings (ident "TxIn") (ident "link")))
        (instance "rx"
          (qualified-type "Deserializer" "T")
          (actuals (int-lit 8))
          (bindings (ident "link") (ident "RxOut")))))))
  (module-extends "FastSerDesLink" "SerDesLink"
    (replace "tx" (qualified-type "FastSerializer" "T"))))
