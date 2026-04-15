(flat-design
  (process "Source" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (var-decl "i" (nat-sugar-type (int-lit 8)))
        (assign (ident "i") (int-lit 0))
        (loop
          (seq
            (sel
              (guard (lt (ident "i") (int-lit 3))
                (seq
                  (send (ident "R") (ident "i"))
                  (assign (ident "i") (add (ident "i") (int-lit 1)))))))))))

  (process "Buffer" "T"
    (ports
      (port "L" - (nat-sugar-type (int-lit 8)))
      (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "x" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "x"))
          (send (ident "R") (ident "x"))))))

  (process "Sink" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "BufTest" "T"
    (ports)
    (subcells
      (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "b" (channel-type (nat-sugar-type (int-lit 8))))
      (instance "src" (named-type "Source")
        (actuals)
        (bindings (ident "a")))
      (instance "buf" (named-type "Buffer")
        (actuals)
        (bindings (ident "a") (ident "b")))
      (instance "sink" (named-type "Sink")
        (actuals)
        (bindings (ident "b"))))))
