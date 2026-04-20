(cast3-file
  (interface "CompoundAssign"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "CompoundAssign" (exports "CompoundAssign")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (seq (assign (ident "x") (int-lit 10)) (assign (ident "x") (add (ident "x") (int-lit 1))) (assign (ident "x") (sub (ident "x") (int-lit 2))) (assign (ident "x") (mul (ident "x") (int-lit 3))) (assign (ident "x") (div (ident "x") (int-lit 4))) (assign (ident "x") (mod (ident "x") (int-lit 5))) (assign (ident "x") (and (ident "x") (int-lit 6))) (assign (ident "x") (or (ident "x") (int-lit 7))) (assign (ident "x") (xor (ident "x") (int-lit 8))) (assign (ident "x") (lshift (ident "x") (int-lit 1))) (assign (ident "x") (rshift (ident "x") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
