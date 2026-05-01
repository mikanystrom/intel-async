(cast3-file
  (interface "GhostTracking"
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255)))))
    (ghost-var "total" (integer #f #f () ()))
    (ghost-var "count" (integer #f #f () ()))
    (invariant "sum_correct" "total = sum of all inputs"))
  (module "GhostTracking" (exports "GhostTracking")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (ghost-var-decl "running_sum" (integer #f #f () ())) (ghost-var-decl "msg_count" (integer #f #f () ())) (chp-block (sequence (ghost-assign (id running_sum) 0) (ghost-assign (id msg_count) 0) (do
          (sequence (recv (id In) (id x)) (ghost-assign (id running_sum) (+ (id running_sum) (id x))) (ghost-assign (id msg_count) (+ (id msg_count) 1)) (eval (apply (id assert) (>= (id running_sum) (id x)))) (send (id Out) (id x))))))))))))))
