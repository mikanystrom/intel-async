(cast3-file
  (interface "MergeProducer"
    (import "MergeTypes")
    (type-opaque "T" (process-type
        (port "Out" + (qualified-type "MergeTypes" "data_t")))))
  (module "MergeProducer" (exports "MergeProducer")
    (import "MergeTypes")
    (reveal "T" (process
      (chp
        (seq (var-decl "n" (qualified-type "MergeTypes" "data_t")) (assign (ident "n") (int-lit 42)) (send (ident "Out") (ident "n"))))))))
