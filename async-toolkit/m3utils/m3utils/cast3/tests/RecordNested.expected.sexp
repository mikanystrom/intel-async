(cast3-file
  (interface "RecordNested"
    (type-def point (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-def rect (record-type
        (field "origin" (id point))
        (field "width" (integer #f #f 16 (0 65535)))
        (field "height" (integer #f #f 16 (0 65535)))))
    (type-opaque T (process-type
        (port R - (id rect))
        (port Area + (integer #f #f 32 (0 4294967295))))))
  (module "RecordNested" (exports "RecordNested")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (id rect) none)) (var1 (decl1 (id a) (integer #f #f 32 (0 4294967295)) none)) (do
          (#t (sequence (recv (id R) (id r)) (assign (id a) (* (member-access (id r) width) (member-access (id r) height))) (send (id Area) (id a)))))))))))
