(cast3-file
  (interface "ErrSeqReal"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ErrSeqReal" (exports "ErrSeqReal")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id trace) (seq-type (integer #f #f () ())) none)) (send (id R) 0)))))))
