(cast3-file
  (interface "GhostTracking"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "total" (nat-unbounded))
    (ghost-var "count" (nat-unbounded))
    (invariant "sum_correct" (string-lit "total = sum of all inputs")))
  (module "GhostTracking" (exports "GhostTracking")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (ghost-var-decl "running_sum" (nat-unbounded)) (ghost-var-decl "msg_count" (nat-unbounded)) (chp-block (seq (ghost-assign (ident "running_sum") (int-lit 0)) (ghost-assign (ident "msg_count") (int-lit 0)) (loop
          (seq (recv (ident "In") (ident "x")) (ghost-assign (ident "running_sum") (add (ident "running_sum") (ident "x"))) (ghost-assign (ident "msg_count") (add (ident "msg_count") (int-lit 1))) (assert (ge (ident "running_sum") (ident "x"))) (send (ident "Out") (ident "x"))))))))))))))
