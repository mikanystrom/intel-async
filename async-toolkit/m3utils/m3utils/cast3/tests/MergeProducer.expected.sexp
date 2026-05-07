(cast3-file
  (interface "MergeProducer"
    (import (id MergeTypes))
    (type-opaque T (process-type
        (port Out + (member-access (id MergeTypes) data_t)))))
  (module "MergeProducer" (exports "MergeProducer")
    (import (id MergeTypes))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (member-access (id MergeTypes) data_t) none)) (sequence (assign (id n) 42) (send (id Out) (id n)))))))))
