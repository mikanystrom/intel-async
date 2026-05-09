(cast3-file
  (interface "AssignField"
    (type-def h (record-type
        (field "src" (integer #f #f 8 (0 255)))
        (field "dst" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssignField" (exports "AssignField")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (id h) none)) (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (member-access (id r) dst) 0) (send (id R) (id x)))))))))
