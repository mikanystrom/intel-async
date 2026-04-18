(cast3-file
  (interface "ExtTask"
    (task-external "dump"
      (formals (formal "L" - (port-type (nat-sugar-type (int-lit 8)))))
      (nat-unbounded))))
