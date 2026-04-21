(cast3-file
  (interface "SatAdd"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 8)))))
    (assume "inputs_bounded" (string-lit "A + B never exceeds 510"))
    (guarantee "output_valid" (string-lit "S = min(A + B, 255)")))
  (module "SatAdd" (exports "SatAdd")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "sum" (int-unbounded)) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "sum") (add (ident "a") (ident "b"))) (sel
                (guard (le (ident "sum") (int-lit 255))
                  (send (ident "S") (ident "sum")))
                (guard (gt (ident "sum") (int-lit 255))
                  (send (ident "S") (int-lit 255)))))))))))))
