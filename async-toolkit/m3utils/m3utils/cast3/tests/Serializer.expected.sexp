(cast3-file
  (generic-interface "Serializer" (params (param-nat W))
    (type-opaque T (process-type
        (port Par - (integer #f #f (id W) ()))
        (port Ser + (integer #f #f (id W) ())))))
  (module "Serializer" (exports "Serializer")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id d0) (integer #f #f (id W) ()) none)) (var1 (decl1 (id d1) (integer #f #f (id W) ()) none)) (sequence (recv (id Par) (id d0)) (recv (id Par) (id d1)) (send (id Ser) (id d0)) (send (id Ser) (id d1))))))))))
  (generic-interface "Deserializer" (params (param-nat W))
    (type-opaque T (process-type
        (port Ser - (integer #f #f (id W) ()))
        (port Par + (integer #f #f (id W) ())))))
  (module "Deserializer" (exports "Deserializer")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id d0) (integer #f #f (id W) ()) none)) (var1 (decl1 (id d1) (integer #f #f (id W) ()) none)) (sequence (recv (id Ser) (id d0)) (recv (id Ser) (id d1)) (send (id Par) (id d0)) (send (id Par) (id d1))))))))))
  (interface "SerDesLink"
    (type-opaque T (process-type
        (port TxIn - (integer #f #f 8 ()))
        (port RxOut + (integer #f #f 8 ())))))
  (interface-inst "Ser8" (instantiated-type (id Serializer) (actuals 8))
)
  (interface-inst "Des8" (instantiated-type (id Deserializer) (actuals 8))
)
  (module "SerDesLink" (exports "SerDesLink")
    (import (id Ser8))
    (import (id Des8))
    (reveal (id T) (process
      (subcells
        (chan-decl link (slack 1))
        (instance tx (instantiated-type (member-access (id Ser8) T) (actuals (id TxIn) (id link))))
        (instance rx (instantiated-type (member-access (id Des8) T) (actuals (id link) (id RxOut)))))))))
