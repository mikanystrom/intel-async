(cast3-file
  (interface "MultiExp"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 16))))))
  (interface "MultiExpSpec"
    (ghost-var "sum_count" (nat-unbounded))
    (guarantee "counted" (ge (ident "sum_count") (int-lit 0))))
  (module "MultiExp" (exports (ident "MultiExp") (ident "MultiExpSpec"))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "result" (nat-sugar-type (int-lit 16))) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "result") (add (ident "a") (ident "b"))) (assert (eq (ident "result") (add (ident "a") (ident "b"))) (string-lit "sum correct")) (send (ident "S") (ident "result")))))))))))
