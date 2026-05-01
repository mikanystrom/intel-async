(cast3-file
  (interface "MIPSTypes"
    (const-def "W" 32)
    (const-def "NREGS" 32)
    (type-def "instr" (record-type
        (field "opcode" (integer #f #f 6 ()))
        (field "rs" (integer #f #f 5 ()))
        (field "rt" (integer #f #f 5 ()))
        (field "rd" (integer #f #f 5 ()))
        (field "shamt" (integer #f #f 5 ()))
        (field "funct" (integer #f #f 6 ()))))
    (type-def "regaddr" (integer #f #f 5 (0 31)))
    (type-def "word" (integer #f #f 32 ())))
  (generic-interface "Fetch" (params (param-nat "W"))
    (import (id MIPSTypes))
    (type-opaque "T" (process-type
        (port "PC" + (member-access (id MIPSTypes) word))
        (port "IMem" - (member-access (id MIPSTypes) instr))
        (port "Instr" + (member-access (id MIPSTypes) instr)))))
  (module "Fetch" (exports "Fetch")
    (import (id MIPSTypes))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl-init "pc" (member-access (id MIPSTypes) word) 0) (do
          (sequence (send (id PC) (id pc)) (chp-block (sequence (var-decl "i" (member-access (id MIPSTypes) instr)) (sequence (recv (id IMem) (id i)) (send (id Instr) (id i)) (assign (id pc) (+ (id pc) (id W))))))))))))))
  (generic-interface "Decode" (params (param-nat "W"))
    (import (id MIPSTypes))
    (type-opaque "T" (process-type
        (port "Instr" - (member-access (id MIPSTypes) instr))
        (port "RsAddr" + (member-access (id MIPSTypes) regaddr))
        (port "RtAddr" + (member-access (id MIPSTypes) regaddr))
        (port "Opcode" + (integer #f #f 6 ())))))
  (module "Decode" (exports "Decode")
    (import (id MIPSTypes))
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "i" (member-access (id MIPSTypes) instr)) (sequence (recv (id Instr) (id i)) (send (id Opcode) (member-access (id i) opcode)) (send (id RsAddr) (member-access (id i) rs)) (send (id RtAddr) (member-access (id i) rt))))))))))
  (interface "FetchDecode"
    (import (id MIPSTypes))
    (type-opaque "T" (process-type
        (port "PC" + (member-access (id MIPSTypes) word))
        (port "IMem" - (member-access (id MIPSTypes) instr))
        (port "RsAddr" + (member-access (id MIPSTypes) regaddr))
        (port "RtAddr" + (member-access (id MIPSTypes) regaddr))
        (port "Opcode" + (integer #f #f 6 ())))))
  (module "FetchDecode" (exports "FetchDecode")
    (import (id Fetch))
    (import (id Decode))
    (import (id MIPSTypes))
    (reveal (id T) (process
      (subcells
        (chan-decl "ibus" (slack 1))
        (instance "f" (instantiated-type (inst-type (id Fetch) (actuals 4) "T") (actuals (id PC) (id IMem) (id ibus))))
        (instance "d" (instantiated-type (inst-type (id Decode) (actuals 4) "T") (actuals (id ibus) (id RsAddr) (id RtAddr) (id Opcode)))))))))
