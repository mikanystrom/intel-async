(cast3-file
  (interface "TransTop"
    (import "Middle")
    (type-opaque "T" (process-type
        (port "Out" + (qualified-type "Middle" "pair")))))
  (module "TransTop" (exports "TransTop")
    (import "Middle")
    (reveal "T" (process
      (chp
        (skip))))))
