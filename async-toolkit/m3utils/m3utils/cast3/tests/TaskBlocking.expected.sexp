(cast3-file
  (interface "TaskBlocking"
    (type-opaque "T" (process-type
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "TaskBlocking" (exports "TaskBlocking")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (seq (assign (id x) 42) (send (id Out) (id x))))))))))
