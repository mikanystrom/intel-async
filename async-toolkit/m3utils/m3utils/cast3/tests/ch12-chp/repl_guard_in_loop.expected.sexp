(cast3-file
  (interface "ReplGuardInLoop"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ReplGuardInLoop" (exports "ReplGuardInLoop")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id flags) (array-type (subrange-type 0 3) (boolean #f)) none)) (var1 (decl1 (id count) (integer #f #f 8 (0 255)) none)) (sequence (assign (array-access (id flags) 0) #t) (assign (array-access (id flags) 1) #t) (assign (array-access (id flags) 2) #t) (assign (array-access (id flags) 3) #t) (assign (id count) 0) (do
                ((< (id count) 4)
                  (nondet-if
                (repl-det-guard "i" (range 0 (- 4 1))
                ((array-access (id flags) (id i))
                  (sequence (assign (array-access (id flags) (id i)) #f) (assign (id count) (+ (id count) 1)))))))) (eval (apply (id print) (id count))) (send (id R) (id count)))))))))
