(cast3-file
  (interface "ExtProc"
    (func-external "compute_log"
      (formals (formal "n" - (nat-unbounded)))
      (nat-unbounded))
    (func-external "magnitude"
      (formals (formal "n" - (int-unbounded)))
      (nat-unbounded))))
