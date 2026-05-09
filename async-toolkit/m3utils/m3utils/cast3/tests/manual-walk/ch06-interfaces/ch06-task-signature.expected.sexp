(cast3-file
  (interface "TaskSig"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (task-forward drain
      (formals (formal "L" - (port-type (integer #f #f 8 (0 255)))))
      (void-type))))
