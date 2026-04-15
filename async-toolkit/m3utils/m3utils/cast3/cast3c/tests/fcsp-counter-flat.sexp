;; Flat-design equivalent of simple_p0.scm for adapter testing.
;; CHP: var x := 0; *[ R!x; x := x + 1 ]
(flat-design
  (process "FcspCounter" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 32))))
    (chp
      (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
           (assign (ident "x") (int-lit 0))
           (loop
             (seq (send (ident "R") (ident "x"))
                  (assign (ident "x") (add (ident "x") (int-lit 1)))))))))
