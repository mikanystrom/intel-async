(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "W" (int-lit 32)))
  (generic-interface "ALU" (params (param-interface "D"))
    (type-def "op" (enum-type "alu_add" "alu_sub" "alu_xor" "alu_and"))
    (type-opaque "T" (process-type
        (port "A" - (field-access (ident "D") "T"))
        (port "B" - (field-access (ident "D") "T"))
        (port "Op" - (ident "op"))
        (port "R" + (field-access (ident "D") "T")))))
  (interface-inst "WordALU" (instantiated-type (ident "ALU") (actuals (ident "Types")))
)
  (interface "TestALU"
    (import (ident "Types"))
    (import (ident "WordALU"))
    (type-opaque "T" (process-type
        (port "A" - (field-access (ident "Types") "word"))
        (port "B" - (field-access (ident "Types") "word"))
        (port "Op" - (field-access (ident "WordALU") "op"))
        (port "R" + (field-access (ident "Types") "word")))))
  (module "TestALU" (exports "TestALU")
    (import (ident "Types"))
    (import (ident "WordALU"))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (field-access (ident "Types") "word")) (var-decl "b" (field-access (ident "Types") "word")) (var-decl "cmd" (field-access (ident "WordALU") "op")) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (recv (ident "Op") (ident "cmd")) (sel
                (guard (eq (ident "cmd") (field-access (ident "WordALU") "alu_add"))
                  (send (ident "R") (add (ident "a") (ident "b"))))
                (guard (eq (ident "cmd") (field-access (ident "WordALU") "alu_sub"))
                  (send (ident "R") (sub (ident "a") (ident "b"))))
                (guard (eq (ident "cmd") (field-access (ident "WordALU") "alu_xor"))
                  (send (ident "R") (bit-xor (ident "a") (ident "b"))))
                (guard (eq (ident "cmd") (field-access (ident "WordALU") "alu_and"))
                  (send (ident "R") (bit-and (ident "a") (ident "b"))))))))))))))
