(cast3-file
  (interface "AssignIntToString"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255))))))
  (module "AssignIntToString" (exports "AssignIntToString")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id s) (string #f) none)) (sequence (recv (id L) (id x)) (assign (id s) (id x)) (eval (apply (id print) (id s))))))))))
