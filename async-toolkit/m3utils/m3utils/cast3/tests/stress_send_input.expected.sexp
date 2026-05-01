(cast3-file
  (interface "StressSendInput"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ())))))
  (module "StressSendInput" (exports "StressSendInput")
    (reveal (id T) (process
      (chp
        (send (id L) 42))))))
