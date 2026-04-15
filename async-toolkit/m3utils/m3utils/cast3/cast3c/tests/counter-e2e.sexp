(flat-design
  (process "Counter" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (var-decl "i" (nat-sugar-type (int-lit 8)))
        (assign (ident "i") (int-lit 0))
        (loop
          (sel
            (guard (lt (ident "i") (int-lit 10))
              (seq
                (send (ident "R") (ident "i"))
                (assign (ident "i") (add (ident "i") (int-lit 1))))))))))

  (process "Printer" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "CounterTest" "T"
    (ports)
    (subcells
      (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
      (instance "ctr" (named-type "Counter")
        (actuals)
        (bindings (ident "c")))
      (instance "prn" (named-type "Printer")
        (actuals)
        (bindings (ident "c"))))))
