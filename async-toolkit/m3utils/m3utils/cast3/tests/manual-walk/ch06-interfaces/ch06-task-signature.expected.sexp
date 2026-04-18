(cast3-file
  (interface "TaskSig"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (task-forward "drain"
      (formals (formal "L" - (port-type (nat-sugar-type (int-lit 8)))))
      (void-type))))
