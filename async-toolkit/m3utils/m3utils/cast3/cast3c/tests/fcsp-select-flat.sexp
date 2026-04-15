;; Flat-design equivalent of select_p.scm (simplified) for adapter testing.
;; CHP: *[ #L -> L?x; R!x [] #M -> M?x; R!x ]
(flat-design
  (process "FcspSelect" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 32)))
           (port "M" - (nat-sugar-type (int-lit 32)))
           (port "R" + (nat-sugar-type (int-lit 32))))
    (chp
      (loop
        (seq (var-decl "x" (nat-sugar-type (int-lit 32)))
             (sel
               (guard (probe (ident "L"))
                 (seq (recv (ident "L") (ident "x"))
                      (send (ident "R") (ident "x"))))
               (guard (probe (ident "M"))
                 (seq (recv (ident "M") (ident "x"))
                      (send (ident "R") (ident "x"))))))))))
