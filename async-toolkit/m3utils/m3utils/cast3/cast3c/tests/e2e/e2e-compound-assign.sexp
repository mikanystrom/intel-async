(cast3-file
  (interface "E2eCompoundAssign"
    (type-opaque "T" (process-type)))
  (module "E2eCompoundAssign" (exports "E2eCompoundAssign")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "x" (nat-sugar-type (int-lit 16)) (int-lit 100)) (chp-block (seq (assign (ident "x") (add (ident "x") (int-lit 10))) (assert (eq (ident "x") (int-lit 110))) (assign (ident "x") (sub (ident "x") (int-lit 10))) (assert (eq (ident "x") (int-lit 100))) (assign (ident "x") (mul (ident "x") (int-lit 2))) (assert (eq (ident "x") (int-lit 200))) (assign (ident "x") (div (ident "x") (int-lit 4))) (assert (eq (ident "x") (int-lit 50))) (assign (ident "x") (mod (ident "x") (int-lit 7))) (assert (eq (ident "x") (int-lit 1))) (assign (ident "x") (int-lit 255)) (assign (ident "x") (and (ident "x") (int-lit 15))) (assert (eq (ident "x") (int-lit 15))) (assign (ident "x") (or (ident "x") (int-lit 240))) (assert (eq (ident "x") (int-lit 255))) (assign (ident "x") (xor (ident "x") (int-lit 170))) (assert (eq (ident "x") (int-lit 85))) (assign (ident "x") (int-lit 1)) (assign (ident "x") (lshift (ident "x") (int-lit 4))) (assert (eq (ident "x") (int-lit 16))) (assign (ident "x") (rshift (ident "x") (int-lit 2))) (assert (eq (ident "x") (int-lit 4))) (print (string-lit "compound assigns ok"))))))))))
