(cast3-file
  (interface "MergeProducer"
    (import (id MergeTypes))
    (type-opaque "T" (process-type
        (port "Out" + (member-access (id MergeTypes) data_t)))))
  (module "MergeProducer" (exports "MergeProducer")
    (import (id MergeTypes))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "n" (member-access (id MergeTypes) data_t)) (sequence (assign (id n) 42) (send (id Out) (id n))))))))))
