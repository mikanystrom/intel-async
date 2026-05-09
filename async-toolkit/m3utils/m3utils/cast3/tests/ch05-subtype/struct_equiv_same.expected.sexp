(cast3-file
  (interface "StructEquivSame"
    (type-def point_a (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-def point_b (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "StructEquivSame" (exports "StructEquivSame")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (id point_a) none)) (var1 (decl1 (id b) (id point_b) none)) (sequence (assign (member-access (id a) x) 10) (assign (member-access (id a) y) 20) (assign (id b) (id a)) (send (id R) (+ (member-access (id b) x) (member-access (id b) y))))))))))
