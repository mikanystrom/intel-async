(cast3-file
  (interface "MergeTop"
    (import "MergeTypes")
    (import "MergeProducer")
    (type-opaque "T" (process-type)))
  (module "MergeTop" (exports "MergeTop")
    (import "MergeTypes")
    (import "MergeProducer")
    (reveal "T" (process
      (subcells
        (chan-decl "out_ch" (channel-type (qualified-type "MergeTypes" "data_t")))
        (new-instance "prod"
          (qualified-type "MergeProducer" "T")
          (bindings (ident "out_ch"))))))))
