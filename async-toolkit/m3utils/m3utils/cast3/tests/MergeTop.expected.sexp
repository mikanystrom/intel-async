(cast3-file
  (interface "MergeTop"
    (import (id MergeTypes))
    (import (id MergeProducer))
    (type-opaque "T" (process-type)))
  (module "MergeTop" (exports "MergeTop")
    (import (id MergeTypes))
    (import (id MergeProducer))
    (reveal (id T) (process
      (subcells
        (chan-decl "out_ch" (slack 1))
        (instance "prod" (instantiated-type (member-access (id MergeProducer) T) (actuals (id out_ch)))))))))
