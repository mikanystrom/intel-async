(cast3-file
  (interface "TaskBlocking"
    (type-opaque "T" (process-type
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "TaskBlocking" (exports "TaskBlocking")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (assign (id x) 42) (send (id Out) (id x))))))))))
