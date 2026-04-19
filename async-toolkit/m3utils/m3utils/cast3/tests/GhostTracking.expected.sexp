(cast3-file
  (interface "GhostTracking"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "total" (nat-unbounded))
    (ghost-var "count" (nat-unbounded))
    (invariant "sum_correct" (string-lit "total = sum of all inputs")))
  (module "GhostTracking" (exports "GhostTracking")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl-init "running_sum" (nat-unbounded) (int-lit 0)) (ghost-var-decl-init "msg_count" (nat-unbounded) (int-lit 0)) (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "In") (ident "x")) (ghost-assign (ident "running_sum") (add (ident "running_sum") (ident "x"))) (ghost-assign (ident "msg_count") (add (ident "msg_count") (int-lit 1))) (assert (ge (ident "running_sum") (ident "x"))) (send (ident "Out") (ident "x"))))))))))
