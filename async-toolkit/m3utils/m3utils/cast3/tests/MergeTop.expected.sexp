(cast3-file
  (interface "MergeTop"
    (import (ident "MergeTypes"))
    (import (ident "MergeProducer"))
    (type-opaque "T" (process-type)))
  (module "MergeTop" (exports "MergeTop")
    (import (ident "MergeTypes"))
    (import (ident "MergeProducer"))
    (reveal (ident "T") (process
      (subcells
        (instance "out_ch" (channel-type (field-access (ident "MergeTypes") "data_t")))
        (instance "prod" (instantiated-type (field-access (ident "MergeProducer") "T") (actuals (ident "out_ch")))))))))
