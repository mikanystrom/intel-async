(cast3-file
  (interface "Counter"
    (type-opaque T (process-type
        (port Inc - (boolean #f))
        (port Val + (integer #f #f 8 (0 255))))))
  (module "Counter" (exports "Counter")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id v) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (boolean #f) none)) (sequence (assign (id v) 0) (do
          (#t (sequence (recv (id Inc) (id b)) (assign (id v) (+ (id v) 1)) (send (id Val) (id v))))))))))))
