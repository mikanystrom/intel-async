(flat-design
  (process "Source" "T"
    (ports (port "A" + (nat-sugar-type (int-lit 8)))
           (port "B" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (send (ident "A") (int-lit 3))
        (send (ident "B") (int-lit 7))
        (send (ident "A") (int-lit 15))
        (send (ident "B") (int-lit 9))
        (send (ident "A") (int-lit 0))
        (send (ident "B") (int-lit 0)))))

  (process "Max" "T"
    (ports (port "A" - (nat-sugar-type (int-lit 8)))
           (port "B" - (nat-sugar-type (int-lit 8)))
           (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "a" (nat-sugar-type (int-lit 8)))
          (var-decl "b" (nat-sugar-type (int-lit 8)))
          (recv (ident "A") (ident "a"))
          (recv (ident "B") (ident "b"))
          (det-sel
            (guard (ge (ident "a") (ident "b"))
              (send (ident "R") (ident "a")))
            (else-guard
              (send (ident "R") (ident "b"))))))))

  (process "Printer" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "MaxTest" "T"
    (ports)
    (subcells
      (chan-decl "ca" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "cb" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "cr" (channel-type (nat-sugar-type (int-lit 8))))
      (instance "src" (named-type "Source")
        (actuals)
        (bindings (ident "ca") (ident "cb")))
      (instance "mx" (named-type "Max")
        (actuals)
        (bindings (ident "ca") (ident "cb") (ident "cr")))
      (instance "prn" (named-type "Printer")
        (actuals)
        (bindings (ident "cr"))))))
