(cast3-file
  (interface "OpsPow"
    (type-opaque T (process-type
        (port R + (integer #f #f 32 (0 4294967295))))))
  (module "OpsPow" (exports "OpsPow")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id b) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id c) (integer #f #f 32 (0 4294967295)) none)) (sequence (assign (id a) 2) (assign (id b) 8) (assign (id c) (** (id a) (id b))) (assign (id c) (** 2 16)) (assign (id c) (** 3 4)) (assign (id c) (** 2 (** 2 3))) (send (id R) (id c)))))))))
