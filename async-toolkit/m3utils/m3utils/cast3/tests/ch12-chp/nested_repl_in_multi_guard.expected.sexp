(cast3-file
  (interface "NestedReplMulti"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "NestedReplMulti" (exports "NestedReplMulti")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 2) (integer #f #f 8 (0 255))) none)) (var1 (decl1 (id done) (boolean #f) none)) (sequence (assign (array-access (id a) 0) 3) (assign (array-access (id a) 1) 2) (assign (array-access (id a) 2) 1) (assign (id done) #f) (nondet-do
                (repl-det-guard "i" (range 0 (- 3 1))
                ((> (array-access (id a) (id i)) 0)
                  (assign (array-access (id a) (id i)) (- (array-access (id a) (id i)) 1))))
                ((not (id done))
                  (assign (id done) (& (& (== (array-access (id a) 0) 0) (== (array-access (id a) 1) 0)) (== (array-access (id a) 2) 0))))) (eval (apply (id print) (array-access (id a) 0))) (eval (apply (id print) (array-access (id a) 1))) (eval (apply (id print) (array-access (id a) 2))) (send (id R) 0))))))))
