(cast3-file
  (interface "GhostVarInit"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var count (integer #f #f () ())))
  (module "GhostVarInit" (exports "GhostVarInit")
    (reveal (id T) (process
      (chp
        (sequence (ghost-assign (id count) 0) (ghost-assign (id count) (+ (id count) 1)) (send (id R) 1)))))))
