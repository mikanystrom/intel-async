(cast3-file
  (interface "ReduceLoops"
    (const-def N 8)
    (type-opaque T (process-type
        (port In - (integer #f #f 8 (0 255)))
        (port Sum + (integer #f #f 32 (0 4294967295)))
        (port Prod + (integer #f #f 32 (0 4294967295)))
        (port AllSet + (boolean #f))
        (port AnySet + (boolean #f))
        (port Par + (integer #f #f 8 (0 255))))))
  (module "ReduceLoops" (exports "ReduceLoops")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 7) (integer #f #f 8 (0 255))) none)) (var1 (decl1 (id b) (array-type (subrange-type 0 7) (boolean #f)) none)) (sequence (sequential-loop i (range 0 (- (id N) 1)) (recv (id In) (array-access (id a) (id i)))) (sequential-loop i (range 0 (- (id N) 1)) (assign (array-access (id b) (id i)) (!= (array-access (id a) (id i)) 0))) (send (id Sum) (loop-expression i (range 0 (- (id N) 1)) + (array-access (id a) (id i)))) (send (id Prod) (loop-expression i (range 0 (- (id N) 1)) * (array-access (id a) (id i)))) (send (id AllSet) (loop-expression i (range 0 (- (id N) 1)) & (array-access (id b) (id i)))) (send (id AnySet) (loop-expression i (range 0 (- (id N) 1)) | (array-access (id b) (id i)))) (send (id Par) (loop-expression i (range 0 (- (id N) 1)) ^ (array-access (id a) (id i)))))))))))
