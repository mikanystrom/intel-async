(cast3-file
  (interface "ProcSig"
    (func-forward "add"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded))
    (func-forward "nop"
      (formals )
      (void-type))))
