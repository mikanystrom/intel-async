(flat-design
  (process "Producer" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (var-decl-init "i" (nat-sugar-type (int-lit 8)) (int-lit 0))
        (loop
          (seq (send (ident "R") (ident "i"))
               (assign (ident "i") (add (ident "i") (int-lit 1))))))))

  (process "Consumer" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq (var-decl "x" (nat-sugar-type (int-lit 8)))
             (recv (ident "L") (ident "x"))
             (print (ident "x"))))))

  (process "ProdCons" "T"
    (ports)
    (subcells
      (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
      (instance "prod" (named-type "Producer")
        (actuals)
        (bindings (ident "c")))
      (instance "cons" (named-type "Consumer")
        (actuals)
        (bindings (ident "c"))))))
