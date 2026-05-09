(cast3-file
  (interface "ArrayRecordEnum"
    (type-def color (enum-type red green blue))
    (type-def pixel (record-type
        (field "c" (id color))
        (field "alpha" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port Idx - (integer #f #f 4 (0 15)))
        (port Pix + (id pixel)))))
  (module "ArrayRecordEnum" (exports "ArrayRecordEnum")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id buf) (array-type (subrange-type 0 15) (id pixel)) none)) (var1 (decl1 (id i) (integer #f #f 4 (0 15)) none)) (do
          (#t (sequence (recv (id Idx) (id i)) (send (id Pix) (array-access (id buf) (id i))))))))))))
