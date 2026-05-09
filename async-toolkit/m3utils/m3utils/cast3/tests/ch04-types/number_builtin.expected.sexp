(cast3-file
  (interface "NumberBuiltin"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "NumberBuiltin" (exports "NumberBuiltin")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 15) (integer #f #f 8 (0 255))) none)) (send (id R) (number (id a)))))))))
