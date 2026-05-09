(cast3-file
  (interface "BitRangeField"
    (type-def word (record-type
        (field "hi" (integer #f #f 16 ()))
        (field "lo" (integer #f #f 16 ()))))
    (type-opaque T (process-type
        (port L - (id word))
        (port R + (integer #f #f 8 ())))))
  (module "BitRangeField" (exports "BitRangeField")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id w) (id word) none)) (do
          (#t (sequence (recv (id L) (id w)) (send (id R) (bits (member-access (id w) lo) 7 0)))))))))))
