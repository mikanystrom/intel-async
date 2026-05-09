(cast3-file
  (interface "InferFromField"
    (type-def point (record-type
        (field "x" (integer #f #f 8 (0 255)))
        (field "y" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "InferFromField" (exports "InferFromField")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id r) (id point) none)) (var1 (decl1 (id v) (integer #f #f 8 (0 255)) none)) (sequence (assign (member-access (id r) x) 10) (assign (id v) (member-access (id r) x)) (send (id R) (id v)))))))))
