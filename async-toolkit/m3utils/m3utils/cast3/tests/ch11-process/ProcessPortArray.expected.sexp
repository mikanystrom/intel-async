(cast3-file
  (interface "ProcessPortArray"
    (type-opaque T (process-type
        (port L - (array-type (subrange-type 0 3) (port-type (integer #f #f 8 (0 255)))))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessPortArray" (exports "ProcessPortArray")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id sum) (integer #f #f 8 (0 255)) none)) (assign (id sum) 0) (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (sequential-loop i (range 0 (- 4 1)) (sequence (recv (array-access (id L) (id i)) (id x)) (assign (id sum) (+ (id sum) (id x))))) (send (id R) (id sum)))))))))
