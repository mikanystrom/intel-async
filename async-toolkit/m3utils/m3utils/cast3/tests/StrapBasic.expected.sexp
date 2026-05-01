(cast3-file
  (interface "StrapBasic"
    (type-opaque "T" (process-type
        (strap-port "Pos" - (integer #f #f 5 (0 31)))
        (port "In" - (integer #f #f 8 ()))
        (port "Out" + (integer #f #f 8 ())))))
  (module "StrapBasic" (exports "StrapBasic")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (do
          (sequence (recv (id In) (id x)) (send (id Out) (+ (id x) (id Pos))))))))))))
