(cast3-file
  (interface "BadExternal"
    (func-external "hash_init"
      (formals )
      (integer #f #f 256 ()))
    (const-def "H0" (apply (id hash_init)))))
