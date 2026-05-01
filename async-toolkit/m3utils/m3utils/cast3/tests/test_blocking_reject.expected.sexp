(cast3-file
  (interface "BlockReject"
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 ()))
        (port "Out" + (integer #f #f 8 ())))))
  (module "BlockReject" (exports "BlockReject")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (do
          (sequence (recv (id In) (id x)) (send (id Out) (id x)))))))))))
