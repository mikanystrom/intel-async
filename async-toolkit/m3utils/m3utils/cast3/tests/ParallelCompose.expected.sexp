(cast3-file
  (interface "ParallelCompose"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "C" - (integer #f #f 8 (0 255)))
        (port "X" + (integer #f #f 8 (0 255)))
        (port "Y" + (integer #f #f 8 (0 255))))))
  (module "ParallelCompose" (exports "ParallelCompose")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (var-decl "c" (integer #f #f 8 (0 255))) (do
          (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b)) (recv (id C) (id c))) (parallel (send (id X) (id a)) (send (id Y) (+ (id b) (id c)))))))))))))
