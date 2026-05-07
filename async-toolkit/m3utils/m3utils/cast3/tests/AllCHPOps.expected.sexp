(cast3-file
  (interface "AllCHPOps"
    (type-opaque T (process-type
        (port In1 - (integer #f #f 16 (0 65535)))
        (port In2 - (integer #f #f 16 (0 65535)))
        (port Out1 + (integer #f #f 16 (0 65535)))
        (port Out2 + (integer #f #f 16 (0 65535)))
        (port Flag + (boolean #f)))))
  (module "AllCHPOps" (exports "AllCHPOps")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id c) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id flag) (boolean #f) none)) (sequence (recv (id In1) (id a)) (recv (id In2) (id b)) (assign (id c) (+ (id a) (id b))) (assign (id c) (- (id c) 1)) (assign (id c) (* (id a) (id b))) (assign (id c) (/ (id c) 2)) (assign (id c) (% (id c) 100)) (assign (id flag) (< (id a) (id b))) (assign (id flag) (== (id a) (id b))) (assign (id c) (& (id a) (id b))) (assign (id c) (| (id a) (id b))) (assign (id c) (^ (id a) (id b))) (assign (id c) (not (id a))) (nondet-if
                (guard (> (id a) (id b))
                  (assign (id c) (id a)))
                (guard (<= (id a) (id b))
                  (assign (id c) (id b)))) (send (id Out1) (id c)) (send (id Out2) (id a)) (send (id Flag) (id flag)) skip (eval (apply (id print) "done")))))))))
