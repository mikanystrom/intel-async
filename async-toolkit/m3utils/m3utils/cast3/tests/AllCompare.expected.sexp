(cast3-file
  (interface "AllCompare"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "R" + (boolean #f)))))
  (module "AllCompare" (exports "AllCompare")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (var-decl "r" (boolean #f)) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id r) (== (id a) (id b))) (assign (id r) (!= (id a) (id b))) (assign (id r) (< (id a) (id b))) (assign (id r) (> (id a) (id b))) (assign (id r) (<= (id a) (id b))) (assign (id r) (>= (id a) (id b))) (send (id R) (id r)))))))))))
