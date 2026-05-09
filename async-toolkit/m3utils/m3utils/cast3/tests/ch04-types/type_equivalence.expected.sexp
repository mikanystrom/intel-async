(cast3-file
  (interface "TypeEquivalence"
    (type-def pair1 (record-type
        (field "x" (integer #f #f 8 (0 255)))
        (field "y" (integer #f #f 8 (0 255)))))
    (type-def pair2 (record-type
        (field "x" (integer #f #f 8 (0 255)))
        (field "y" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "TypeEquivalence" (exports "TypeEquivalence")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (id pair1) none)) (var1 (decl1 (id b) (id pair2) none)) (sequence (assign (member-access (id a) x) 1) (assign (member-access (id a) y) 2) (assign (id b) (id a)) (send (id R) (+ (member-access (id b) x) (member-access (id b) y))))))))))
