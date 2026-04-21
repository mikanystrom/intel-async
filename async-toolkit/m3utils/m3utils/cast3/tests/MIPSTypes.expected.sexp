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
  (interface "Fetch" (params (param-nat "W"))
    (import (ident "MIPSTypes"))
    (type-opaque "T" (process-type
        (port "PC" + (field-access (ident "MIPSTypes") "word"))
        (port "IMem" - (field-access (ident "MIPSTypes") "instr"))
        (port "Instr" + (field-access (ident "MIPSTypes") "instr")))))
  (module "Fetch" (exports "Fetch")
    (import (ident "MIPSTypes"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl-init "pc" (field-access (ident "MIPSTypes") "word") (int-lit 0)) (loop
          (seq (send (ident "PC") (ident "pc")) (chp-block (seq (var-decl "i" (field-access (ident "MIPSTypes") "instr")) (seq (recv (ident "IMem") (ident "i")) (send (ident "Instr") (ident "i")) (assign (ident "pc") (add (ident "pc") (ident "W"))))))))))))))
  (interface "Decode" (params (param-nat "W"))
    (import (ident "MIPSTypes"))
    (type-opaque "T" (process-type
        (port "Instr" - (field-access (ident "MIPSTypes") "instr"))
        (port "RsAddr" + (field-access (ident "MIPSTypes") "regaddr"))
        (port "RtAddr" + (field-access (ident "MIPSTypes") "regaddr"))
        (port "Opcode" + (bits-type (int-lit 6))))))
  (module "Decode" (exports "Decode")
    (import (ident "MIPSTypes"))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "i" (field-access (ident "MIPSTypes") "instr")) (seq (recv (ident "Instr") (ident "i")) (send (ident "Opcode") (field-access (ident "i") "opcode")) (send (ident "RsAddr") (field-access (ident "i") "rs")) (send (ident "RtAddr") (field-access (ident "i") "rt"))))))))))
  (interface "FetchDecode"
    (import (ident "MIPSTypes"))
    (type-opaque "T" (process-type
        (port "PC" + (field-access (ident "MIPSTypes") "word"))
        (port "IMem" - (field-access (ident "MIPSTypes") "instr"))
        (port "RsAddr" + (field-access (ident "MIPSTypes") "regaddr"))
        (port "RtAddr" + (field-access (ident "MIPSTypes") "regaddr"))
        (port "Opcode" + (bits-type (int-lit 6))))))
  (module "FetchDecode" (exports "FetchDecode")
    (import (ident "Fetch"))
    (import (ident "Decode"))
    (import (ident "MIPSTypes"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "ibus" (channel-type (field-access (ident "MIPSTypes") "instr")))
        (new-instance "f"
          (inst-type (ident "Fetch") (actuals (int-lit 4)) "T")
          (bindings (ident "PC") (ident "IMem") (ident "ibus")))
        (new-instance "d"
          (inst-type (ident "Decode") (actuals (int-lit 4)) "T")
          (bindings (ident "ibus") (ident "RsAddr") (ident "RtAddr") (ident "Opcode"))))))))
