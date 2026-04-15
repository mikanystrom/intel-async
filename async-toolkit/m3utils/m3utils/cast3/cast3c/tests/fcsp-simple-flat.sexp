;; Flat-design equivalent of simple_p.scm for adapter testing.
;; CHP: *[ L?x; print(x) ]
(flat-design
  (process "FcspSimple" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 32))))
    (chp
      (loop
        (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
             (recv (ident "L") (ident "x"))
             (print (ident "x")))))))
