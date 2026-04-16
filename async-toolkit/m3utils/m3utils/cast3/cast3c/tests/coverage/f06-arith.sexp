(cast3-file
  (interface "F06Arith"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "F06Arith" (exports "F06Arith")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 16))) (assign (ident "x") (add (int-lit 2) (int-lit 3))) (assign (ident "x") (mul (ident "x") (int-lit 4))) (assign (ident "x") (sub (ident "x") (int-lit 1))) (assign (ident "x") (div (ident "x") (int-lit 2))) (assign (ident "x") (mod (ident "x") (int-lit 5))) (send (ident "R") (ident "x"))))))))
