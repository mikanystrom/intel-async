(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "W" (int-lit 32)))
  (generic-interface "ALU" (params (param-interface "D"))
    (type-def "op" (enum-type "alu_add" "alu_sub" "alu_xor" "alu_and"))
    (type-opaque "T"
      (process-type
        (port "A" - (qualified-type "D" "T"))
        (port "B" - (qualified-type "D" "T"))
        (port "Op" - (named-type "op"))
        (port "R" + (qualified-type "D" "T")))))
  (interface-inst "WordALU" "ALU" (actuals (ident "Types")))
  (interface "TestALU"
    (import "Types")
    (import "WordALU")
    (type-opaque "T"
      (process-type
        (port "A" - (qualified-type "Types" "word"))
        (port "B" - (qualified-type "Types" "word"))
        (port "Op" - (qualified-type "WordALU" "op"))
        (port "R" + (qualified-type "Types" "word")))))
  (module "TestALU" (exports "TestALU")
    (import "Types")
    (import "WordALU")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "a" (qualified-type "Types" "word"))
            (var-decl "b" (qualified-type "Types" "word"))
            (var-decl "cmd" (qualified-type "WordALU" "op"))
            (recv (ident "A") (ident "a"))
            (recv (ident "B") (ident "b"))
            (recv (ident "Op") (ident "cmd"))
            (sel
              (guard (eq (ident "cmd") (qualified "WordALU" "alu_add"))
                (send (ident "R") (add (ident "a") (ident "b"))))
              (guard (eq (ident "cmd") (qualified "WordALU" "alu_sub"))
                (send (ident "R") (sub (ident "a") (ident "b"))))
              (guard (eq (ident "cmd") (qualified "WordALU" "alu_xor"))
                (send (ident "R") (xor (ident "a") (ident "b"))))
              (guard (eq (ident "cmd") (qualified "WordALU" "alu_and"))
                (send (ident "R") (and (ident "a") (ident "b"))))))))))))
