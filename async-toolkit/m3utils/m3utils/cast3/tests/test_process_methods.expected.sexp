(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Inc" - (boolean #f))
        (port "Val" + (integer #f #f 8 (0 255))))))
  (module "Counter" (exports "Counter")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "v" (integer #f #f 8 (0 255))) (var-decl "b" (boolean #f)) (sequence (assign (id v) 0) (do
          (sequence (recv (id Inc) (id b)) (assign (id v) (+ (id v) 1)) (send (id Val) (id v))))))))))))
