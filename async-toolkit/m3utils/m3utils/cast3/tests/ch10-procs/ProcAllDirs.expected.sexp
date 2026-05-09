(cast3-file
  (interface "ProcAllDirs"
    (func-forward transform
      (formals (formal "input" - (integer #f #f () ())) (formal "output" + (integer #f #f () ())) (formal "state" +- (integer #f #f () ())))
      (void-type)))
  (module "ProcAllDirs" (exports "ProcAllDirs")
    (func-def transform
      (formals (formal "input" - (integer #f #f () ())) (formal "output" + (integer #f #f () ())) (formal "state" +- (integer #f #f () ())))
      (void-type)
      (sequence (assign (id output) (+ (id input) (id state))) (assign (id state) (+ (id state) 1))))))
