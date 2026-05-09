(cast3-file
  (interface "AssignRecordSame"
    (type-def pair (record-type
        (field "a" (integer #f #f 8 (0 255)))
        (field "b" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "AssignRecordSame" (exports "AssignRecordSame")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id p) (id pair) none)) (var1 (decl1 (id q) (id pair) none)) (sequence (assign (member-access (id p) a) 1) (assign (member-access (id p) b) 2) (assign (id q) (id p)) (send (id R) (+ (member-access (id q) a) (member-access (id q) b))))))))))
