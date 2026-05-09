(cast3-file
  (interface "StringCat"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "StringCat" (exports "StringCat")
    (reveal (id T) (process
      (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (eval (apply (id print) (+ "received: " "value"))) (send (id R) (id x)))))))))))
