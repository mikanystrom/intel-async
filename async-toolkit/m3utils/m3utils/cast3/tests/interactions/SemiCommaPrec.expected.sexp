(cast3-file
  (interface "SemiCommaPrec"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port X + (integer #f #f 8 (0 255)))
        (port Y + (integer #f #f 8 (0 255))))))
  (module "SemiCommaPrec" (exports "SemiCommaPrec")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (sequence (recv (id A) (id a)) (parallel (send (id X) (id a)) (send (id Y) (id a))) (recv (id B) (id b)))))))))
