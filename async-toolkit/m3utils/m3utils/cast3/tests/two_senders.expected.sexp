(cast3-file
  (interface "TwoSenders"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "TwoSenders" (exports "TwoSenders")
    (reveal (id T) (process
      (chp
        (parallel (send (id R) 1) (send (id R) 2)))))))
