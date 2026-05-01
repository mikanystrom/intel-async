(cast3-file
  (interface "NondetSel"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "NondetSel" (exports "NondetSel")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (loop
          (seq (recv (id A) (id a)) (recv (id B) (id b)) (sel
                (guard (> (id a) (id b))
                  (send (id R) (id a)))
                (guard (> (id b) (id a))
                  (send (id R) (id b)))
                (guard (== (id a) (id b))
                  (send (id R) (id a)))))))))))))
