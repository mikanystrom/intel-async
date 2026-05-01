(cast3-file
  (interface "GCD"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 32 (0 4294967295)))
        (port "B" - (integer #f #f 32 (0 4294967295)))
        (port "Result" + (integer #f #f 32 (0 4294967295))))))
  (module "GCD" (exports "GCD")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (integer #f #f 32 (0 4294967295))) (var-decl "b" (integer #f #f 32 (0 4294967295))) (seq (recv (id A) (id a)) (recv (id B) (id b)) (ghost-var-decl "iters" (integer #f #f () ())) (chp-block (seq (ghost-assign (id iters) 0) (loop
          (sel
                (guard (!= (id a) (id b))
                  (seq (sel
                (guard (> (id a) (id b))
                  (assign (id a) (- (id a) (id b))))
                (guard (> (id b) (id a))
                  (assign (id b) (- (id b) (id a))))) (ghost-assign (id iters) (+ (id iters) 1)))))) (assert (== (id a) (id b))) (send (id Result) (id a)))))))))))))
