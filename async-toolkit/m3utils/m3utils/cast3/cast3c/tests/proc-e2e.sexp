(flat-design
  (func-def "dbl"
    (formals (formal "x" (nat-sugar-type (int-lit 8))))
    (nat-sugar-type (int-lit 8))
    (assign (ident "dbl") (add (ident "x") (ident "x"))))

  (process "ProcTest" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8)))
           (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (send (ident "R") (call "dbl" (ident "v")))))))

  (process "Source" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (send (ident "R") (int-lit 3))
        (send (ident "R") (int-lit 10))
        (send (ident "R") (int-lit 100)))))

  (process "Printer" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "ProcTestTop" "T"
    (ports)
    (subcells
      (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "b" (channel-type (nat-sugar-type (int-lit 8))))
      (instance "src" (named-type "Source")
        (actuals)
        (bindings (ident "a")))
      (instance "dut" (named-type "ProcTest")
        (actuals)
        (bindings (ident "a") (ident "b")))
      (instance "prn" (named-type "Printer")
        (actuals)
        (bindings (ident "b"))))))
