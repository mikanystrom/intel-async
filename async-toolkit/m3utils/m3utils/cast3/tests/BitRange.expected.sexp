(cast3-file
  (interface "BitRange"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 32 ()))
        (port "Lo" + (integer #f #f 8 ()))
        (port "Hi" + (integer #f #f 8 ())))))
  (module "BitRange" (exports "BitRange")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 32 ())) (do
          (sequence (recv (id A) (id x)) (send (id Lo) (bits (id x) 7 0)) (send (id Hi) (bits (id x) 31 24)))))))))))
