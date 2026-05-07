(cast3-file
  (interface "TaskWait"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 ()))
        (port Out + (integer #f #f 8 ())))))
  (module "TaskWait" (exports "TaskWait")
    (reveal (id T) (process
      (chp
        (do
          (nondet-if
                (guard (probe (id A))
                  (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id A) (id x)) (send (id Out) (id x)))))
                (guard (probe (id B))
                  (sequence (var1 (decl1 (id y) (integer #f #f 8 ()) none)) (sequence (recv (id B) (id y)) (send (id Out) (id y))))))))))))
