(cast3-file
  (interface "ErrSeqReal"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrSeqReal" (exports "ErrSeqReal")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "trace" (seq-type (integer #f #f () ()))) (send (id R) 0))))))))
