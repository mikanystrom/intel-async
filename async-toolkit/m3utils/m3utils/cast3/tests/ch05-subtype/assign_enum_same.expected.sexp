(cast3-file
  (interface "AssignEnumSame"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "AssignEnumSame" (exports "AssignEnumSame")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (id color) none)) (var1 (decl1 (id b) (id color) none)) (sequence (assign (id a) (member-access (id color) green)) (assign (id b) (id a)) (send (id R) (apply (id ord) (id b))))))))))
