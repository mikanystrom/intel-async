(cast3-file
  (interface "FieldAccess"
    (type-def hdr (record-type
        (field "a" (integer #f #f 4 ()))
        (field "b" (integer #f #f 4 ()))))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "FieldAccess" (exports "FieldAccess")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id h) (id hdr) none)) (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (member-access (id h) a) (bits (id x) 7 4)) (assign (member-access (id h) b) (bits (id x) 3 0)) (send (id R) (+ (member-access (id h) a) (member-access (id h) b))))))))))
