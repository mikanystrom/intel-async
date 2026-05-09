(cast3-file
  (interface "RevealConc"
    (type-def word (integer #f #f 32 ()))
    (type-opaque T (process-type
        (port R + (id word)))))
  (module "RevealConc" (exports "RevealConc")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 32 ())))
      (chp
        (send (id R) 0))))))
