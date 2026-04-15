;; Flat-design equivalent of constant_p.scm for adapter testing.
;; CHP: var x; var y; y := 32; x := y; print(x)
(flat-design
  (process "FcspConstant" "T"
    (ports)
    (chp
      (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
           (var-decl "y" (nat-sugar-type (int-lit 32)))
           (assign (ident "y") (int-lit 32))
           (assign (ident "x") (ident "y"))
           (print (ident "x"))))))
