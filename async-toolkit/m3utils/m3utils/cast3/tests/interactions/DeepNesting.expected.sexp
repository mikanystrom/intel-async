(cast3-file
  (interface "DeepNesting"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port X + (integer #f #f 8 (0 255)))
        (port Y + (integer #f #f 8 (0 255))))))
  (module "DeepNesting" (exports "DeepNesting")
    (reveal (id T) (process
      (chp
        (parallel (do
          (#t (if
                ((probe (id A))
                  (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (sequence (recv (id A) (id a)) (send (id X) (id a)))))
                ((probe (id B))
                  (sequence (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (sequence (recv (id B) (id b)) (send (id Y) (id b)))))))) (do
          (#t (nondet-if
                ((probe (id A))
                  (sequence (var1 (decl1 (id a2) (integer #f #f 8 (0 255)) none)) (sequence (recv (id A) (id a2)) (send (id Y) (id a2))))))))))))))
