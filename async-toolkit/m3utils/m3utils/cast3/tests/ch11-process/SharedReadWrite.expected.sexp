(cast3-file
  (interface "SharedReadWrite"
    (type-opaque T (process-type
        (strap-port counter - (integer #f #f () ()))
        (port L - (integer #f #f 8 (0 255))))))
  (module "SharedReadWrite" (exports "SharedReadWrite")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (assign (id counter) (+ (id counter) 1)))))))))))
