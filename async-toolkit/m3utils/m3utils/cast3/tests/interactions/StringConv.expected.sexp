(cast3-file
  (interface "StringConv"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255))))))
  (module "StringConv" (exports "StringConv")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (eval (apply (id print) (+ "hex: " (string-conv (id x) 16)))) (eval (apply (id print) (+ "dec: " (string-conv (id x) 10)))))))))))))
