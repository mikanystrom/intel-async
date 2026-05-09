(cast3-file
  (interface "ProcessMultiPort"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port X + (integer #f #f 8 (0 255)))
        (port Y + (integer #f #f 8 (0 255))))))
  (module "ProcessMultiPort" (exports "ProcessMultiPort")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b))) (parallel (send (id X) (+ (id a) (id b))) (send (id Y) (* (id a) (id b)))))))))))))
