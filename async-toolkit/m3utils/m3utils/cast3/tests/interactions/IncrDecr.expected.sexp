(cast3-file
  (interface "IncrDecr"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "IncrDecr" (exports "IncrDecr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (assign (id x) 5) (sequence (post-inc (id x)) (send (id R) (id x)) (post-dec (id x)) (send (id R) (id x)))))))))
