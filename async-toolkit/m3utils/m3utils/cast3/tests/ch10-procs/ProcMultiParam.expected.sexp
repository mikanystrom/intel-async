(cast3-file
  (interface "ProcMultiParam"
    (func-forward combine
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())) (formal "c" - (integer #f #f () ())) (formal "out" + (integer #f #f () ())))
      (void-type)))
  (module "ProcMultiParam" (exports "ProcMultiParam")
    (func-def combine
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())) (formal "c" - (integer #f #f () ())) (formal "out" + (integer #f #f () ())))
      (void-type)
      (assign (id out) (+ (+ (id a) (id b)) (id c))))))
