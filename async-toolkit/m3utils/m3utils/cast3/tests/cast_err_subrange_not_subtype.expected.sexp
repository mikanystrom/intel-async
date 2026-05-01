(cast3-file
  (interface "SubrangeErr"
    (type-opaque "T" (process-type
        (port "N" - (integer #f #f 8 (0 255)))
        (port "W" + (integer #f #f 7 (0 99))))))
  (module "SubrangeErr" (exports "SubrangeErr")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "n" (integer #f #f 8 (0 255))) (sequence (recv (id N) (id n)) (send (id W) (id n))))))))))
