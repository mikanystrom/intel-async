(cast3-file
  (generic-interface "Serializer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "Par" - (bits-type (ident "W")))
        (port "Ser" + (bits-type (ident "W"))))))
  (module "Serializer" (exports "Serializer")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "d0" (bits-type (ident "W"))) (var-decl "d1" (bits-type (ident "W"))) (seq (recv (ident "Par") (ident "d0")) (recv (ident "Par") (ident "d1")) (send (ident "Ser") (ident "d0")) (send (ident "Ser") (ident "d1"))))))))))
  (generic-interface "Deserializer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "Ser" - (bits-type (ident "W")))
        (port "Par" + (bits-type (ident "W"))))))
  (module "Deserializer" (exports "Deserializer")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "d0" (bits-type (ident "W"))) (var-decl "d1" (bits-type (ident "W"))) (seq (recv (ident "Ser") (ident "d0")) (recv (ident "Ser") (ident "d1")) (send (ident "Par") (ident "d0")) (send (ident "Par") (ident "d1"))))))))))
  (interface "SerDesLink"
    (type-opaque "T" (process-type
        (port "TxIn" - (bits-type (int-lit 8)))
        (port "RxOut" + (bits-type (int-lit 8))))))
  (interface-inst "Ser8" (instantiated-type (ident "Serializer") (actuals (int-lit 8)))
)
  (interface-inst "Des8" (instantiated-type (ident "Deserializer") (actuals (int-lit 8)))
)
  (module "SerDesLink" (exports "SerDesLink")
    (import (ident "Ser8"))
    (import (ident "Des8"))
    (reveal (ident "T") (process
      (subcells
        (instance "link" (channel-type (bits-type (int-lit 8))))
        (instance "tx" (instantiated-type (field-access (ident "Ser8") "T") (actuals (ident "TxIn") (ident "link"))))
        (instance "rx" (instantiated-type (field-access (ident "Des8") "T") (actuals (ident "link") (ident "RxOut")))))))))
