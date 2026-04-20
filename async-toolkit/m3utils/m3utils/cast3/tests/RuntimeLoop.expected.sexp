(cast3-file
  (interface "RuntimeLoop"
    (type-opaque "T" (process-type
        (port "Count" - (nat-sugar-type (int-lit 8)))
        (port "Sum" + (nat-sugar-type (int-lit 16))))))
  (module "RuntimeLoop" (exports "RuntimeLoop")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (var-decl "sum" (nat-sugar-type (int-lit 16))) (loop
          (seq (recv (ident "Count") (ident "n")) (assign (ident "sum") (int-lit 0)) (elab-loop "i" (range (int-lit 0) (sub (ident "n") (int-lit 1))) (assign (ident "sum") (add (ident "sum") (ident "i")))) (send (ident "Sum") (ident "sum")))))))))))
