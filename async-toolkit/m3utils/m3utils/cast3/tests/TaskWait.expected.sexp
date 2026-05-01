(cast3-file
  (interface "TaskWait"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 ()))
        (port "B" - (integer #f #f 8 ()))
        (port "Out" + (integer #f #f 8 ())))))
  (module "TaskWait" (exports "TaskWait")
    (reveal (id T) (process
      (chp
        (chp-block (loop
          (sel
                (guard (probe (id A))
                  (chp-block (seq (var-decl "x" (integer #f #f 8 ())) (seq (recv (id A) (id x)) (send (id Out) (id x))))))
                (guard (probe (id B))
                  (chp-block (seq (var-decl "y" (integer #f #f 8 ())) (seq (recv (id B) (id y)) (send (id Out) (id y))))))))))))))
