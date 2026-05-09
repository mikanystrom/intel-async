(cast3-file
  (interface "OpQualifiedField"
    (type-def pair (record-type
        (field "x" (integer #f #f 8 (0 255)))
        (field "y" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "OpQualifiedField" (exports "OpQualifiedField")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id p) (member-access (id OpQualifiedTypes) pair) none)) (sequence (assign (member-access (id p) x) 10) (assign (member-access (id p) y) 20) (send (id R) (+ (member-access (id p) x) (member-access (id p) y))))))))))
