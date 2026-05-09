(cast3-file
  (interface "ExtProc"
    (func-external compute_log
      (formals (formal "n" - (integer #f #f () ())))
      (integer #f #f () ()))
    (func-external magnitude
      (formals (formal "n" - (integer #f #t () ())))
      (integer #f #f () ()))))
