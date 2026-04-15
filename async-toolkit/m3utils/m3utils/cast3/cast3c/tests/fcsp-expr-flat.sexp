;; Flat-design equivalent of expressions_p.scm (simplified) for adapter testing.
;; CHP: var x,y,z,t; x:=10; y:=20; t:=x+y+z+t; z:=x*2; y:=z+x-3; print(t); print(y); print(z)
(flat-design
  (process "FcspExpr" "T"
    (ports)
    (chp
      (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
           (var-decl "y" (nat-sugar-type (int-lit 32)))
           (var-decl "z" (nat-sugar-type (int-lit 32)))
           (var-decl "t" (nat-sugar-type (int-lit 32)))
           (assign (ident "x") (int-lit 10))
           (assign (ident "y") (int-lit 20))
           (assign (ident "t") (add (add (add (ident "x") (ident "y")) (ident "z")) (ident "t")))
           (assign (ident "z") (mul (ident "x") (int-lit 2)))
           (assign (ident "y") (sub (add (ident "z") (ident "x")) (int-lit 3)))
           (print (ident "t"))
           (print (ident "y"))
           (print (ident "z"))))))
