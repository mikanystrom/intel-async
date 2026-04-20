(cast3-file
  (interface "MergeProducer"
    (import (ident "MergeTypes"))
    (type-opaque "T" (process-type
        (port "Out" + (field-access (ident "MergeTypes") "data_t")))))
  (module "MergeProducer" (exports "MergeProducer")
    (import (ident "MergeTypes"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (field-access (ident "MergeTypes") "data_t")) (seq (assign (ident "n") (int-lit 42)) (send (ident "Out") (ident "n"))))))))))
