(cast3-file
  (interface "ReplSelRuntimeBound"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ReplSelRuntimeBound" (exports "ReplSelRuntimeBound")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id n) 4) (assign (id x) 2) (repl-nondet-if "i" (range 0 (- (id n) 1))
                ((== (id x) (id i))
                  (eval (apply (id print) (id i))))) (send (id R) (id x)))))))))
