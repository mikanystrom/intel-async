(cast3-file
  (interface "ProcVarBegin"
    (func-forward "median"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())) (formal "c" - (integer #f #f () ())))
      (integer #f #f () ())))
  (module "ProcVarBegin" (exports "ProcVarBegin")
    (func-def "median"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())) (formal "c" - (integer #f #f () ())))
      (integer #f #f () ())
      (sequence (var1 (decl1 (id lo) (integer #f #f () ()) none)) (var1 (decl1 (id hi) (integer #f #f () ()) none)) (var1 (decl1 (id mid) (integer #f #f () ()) none)) (sequence (if
                ((<= (id a) (id b))
                  (sequence (assign (id lo) (id a)) (assign (id hi) (id b))))
                (else
                  (sequence (assign (id lo) (id b)) (assign (id hi) (id a))))) (if
                ((<= (id c) (id lo))
                  (assign (id mid) (id lo)))
                ((>= (id c) (id hi))
                  (assign (id mid) (id hi)))
                (else
                  (assign (id mid) (id c)))) (assign (id median) (id mid)))))))
