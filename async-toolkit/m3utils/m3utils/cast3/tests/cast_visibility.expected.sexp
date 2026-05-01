(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Inc" - (boolean #f))
        (port "Val" + (integer #f #f 16 (0 65535))))))
  (module "Counter" (exports "Counter")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "n" (integer #f #f 16 (0 65535))) (sequence (assign (id n) 0) (do
          (sequence (recv (id Inc) (id n)) (assign (id n) (+ (id n) 1)) (send (id Val) (id n))))))))))))
