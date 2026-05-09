(cast3-file
  (interface "PrintOverloads"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255))))))
  (module "PrintOverloads" (exports "PrintOverloads")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (eval (apply (id print) "value: ")) (eval (apply (id print) (id x))) (eval (apply (id print) (> (id x) 0))))))))))))
