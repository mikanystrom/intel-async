(cast3-file
  (interface "OpsAndShort"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsAndShort" (exports "OpsAndShort")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (boolean #f) none)) (sequence (ghost-assign (id call_count) 0) (assign (id r) (&& #f (apply (id side_effect) 42))) (eval (apply (id assert) (== (id r) #f))) (eval (apply (id assert) (== (id call_count) 0))) (assign (id r) (&& #t (apply (id side_effect) 99))) (eval (apply (id assert) (== (id r) #t))) (eval (apply (id assert) (== (id call_count) 1))) (send (id R) (id r)))))))))
