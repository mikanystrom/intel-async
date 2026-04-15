(flat-design
  (type-def "pair" (record-type
    (field "hi" (bits-type (int-lit 4)))
    (field "lo" (bits-type (int-lit 4)))))

  (process "SwapNibbles" "T"
    (ports (port "L" - (bits-type (int-lit 8)))
           (port "R" + (bits-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "x" (bits-type (int-lit 8)))
          (var-decl "p" (named-type "pair"))
          (recv (ident "L") (ident "x"))
          (assign (ident "p") (unpack (ident "x")))
          (var-decl "tmp" (bits-type (int-lit 4)))
          (assign (ident "tmp") (field-access (ident "p") "hi"))
          (assign (field-access (ident "p") "hi") (field-access (ident "p") "lo"))
          (assign (field-access (ident "p") "lo") (ident "tmp"))
          (send (ident "R") (pack (ident "p")))))))

  (process "Source" "T"
    (ports (port "R" + (bits-type (int-lit 8))))
    (chp
      (seq
        (send (ident "R") (int-lit 171))
        (send (ident "R") (int-lit 240))
        (send (ident "R") (int-lit 18)))))

  (process "Printer" "T"
    (ports (port "L" - (bits-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (bits-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "StructTestTop" "T"
    (ports)
    (subcells
      (chan-decl "a" (channel-type (bits-type (int-lit 8))))
      (chan-decl "b" (channel-type (bits-type (int-lit 8))))
      (instance "src" (named-type "Source")
        (actuals)
        (bindings (ident "a")))
      (instance "swap" (named-type "SwapNibbles")
        (actuals)
        (bindings (ident "a") (ident "b")))
      (instance "prn" (named-type "Printer")
        (actuals)
        (bindings (ident "b"))))))
