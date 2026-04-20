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
        (chan-decl "out_ch" (channel-type (field-access (ident "MergeTypes") "data_t")))
        (new-instance "prod"
          (field-access (ident "MergeProducer") "T")
          (bindings (ident "out_ch"))))))))
