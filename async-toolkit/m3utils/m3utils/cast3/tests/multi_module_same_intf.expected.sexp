(cast3-file
  (interface "Adder"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 8))))))
  (module "Adder" (exports "Adder")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (send (ident "S") (add (ident "a") (ident "b")))))))))))
  (module "SaturatingAdder" (exports (ident "Adder"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "sum" (nat-sugar-type (int-lit 16))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "sum") (add (ident "a") (ident "b"))) (sel
                (guard (le (ident "sum") (int-lit 255))
                  (send (ident "S") (ident "sum")))
                (guard (gt (ident "sum") (int-lit 255))
                  (send (ident "S") (int-lit 255)))))))))))))
