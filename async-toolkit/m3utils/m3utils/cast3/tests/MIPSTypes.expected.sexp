(cast3-file
  (interface "MIPSTypes"
    (const-def "W" (int-lit 32))
    (const-def "NREGS" (int-lit 32))
    (type-def "instr" (record-type
        (field "opcode" (bits-type (int-lit 6)))
        (field "rs" (bits-type (int-lit 5)))
        (field "rt" (bits-type (int-lit 5)))
        (field "rd" (bits-type (int-lit 5)))
        (field "shamt" (bits-type (int-lit 5)))
        (field "funct" (bits-type (int-lit 6)))))
    (type-def "regaddr" (nat-type (int-lit 0) (sub (ident "NREGS") (int-lit 1))))
    (type-def "word" (bits-type (int-lit 32))))
  (generic-interface "Fetch" (params (param-nat "W"))
    (import "MIPSTypes")
    (type-opaque "T" (process-type
        (port "PC" + (qualified-type "MIPSTypes" "word"))
        (port "IMem" - (qualified-type "MIPSTypes" "instr"))
        (port "Instr" + (qualified-type "MIPSTypes" "instr")))))
  (generic-module "Fetch" (params (param-nat "W")) (exports "Fetch")
    (import "MIPSTypes")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "pc" (qualified-type "MIPSTypes" "word") (int-lit 0)) (loop
          (seq (send (ident "PC") (ident "pc")) (var-decl "i" (qualified-type "MIPSTypes" "instr")) (recv (ident "IMem") (ident "i")) (send (ident "Instr") (ident "i")) (assign (ident "pc") (add (ident "pc") (ident "W"))))))))))
  (generic-interface "Decode" (params (param-nat "W"))
    (import "MIPSTypes")
    (type-opaque "T" (process-type
        (port "Instr" - (qualified-type "MIPSTypes" "instr"))
        (port "RsAddr" + (qualified-type "MIPSTypes" "regaddr"))
        (port "RtAddr" + (qualified-type "MIPSTypes" "regaddr"))
        (port "Opcode" + (bits-type (int-lit 6))))))
  (generic-module "Decode" (params (param-nat "W")) (exports "Decode")
    (import "MIPSTypes")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "i" (qualified-type "MIPSTypes" "instr")) (recv (ident "Instr") (ident "i")) (send (ident "Opcode") (field-access (ident "i") "opcode")) (send (ident "RsAddr") (field-access (ident "i") "rs")) (send (ident "RtAddr") (field-access (ident "i") "rt"))))))))
  (interface "FetchDecode"
    (import "MIPSTypes")
    (type-opaque "T" (process-type
        (port "PC" + (qualified-type "MIPSTypes" "word"))
        (port "IMem" - (qualified-type "MIPSTypes" "instr"))
        (port "RsAddr" + (qualified-type "MIPSTypes" "regaddr"))
        (port "RtAddr" + (qualified-type "MIPSTypes" "regaddr"))
        (port "Opcode" + (bits-type (int-lit 6))))))
  (module "FetchDecode" (exports "FetchDecode")
    (import "Fetch")
    (import "Decode")
    (import "MIPSTypes")
    (reveal "T" (process
      (subcells
        (chan-decl "ibus" (channel-type (qualified-type "MIPSTypes" "instr")))
        (new-instance "f"
          (inst-type "(qualified-type "Fetch" "T")" (actuals (int-lit 4)) "")
          (bindings (ident "PC") (ident "IMem") (ident "ibus")))
        (new-instance "d"
          (inst-type "(qualified-type "Decode" "T")" (actuals (int-lit 4)) "")
          (bindings (ident "ibus") (ident "RsAddr") (ident "RtAddr") (ident "Opcode"))))))))
