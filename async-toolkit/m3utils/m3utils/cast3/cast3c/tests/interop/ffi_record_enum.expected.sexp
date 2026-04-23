(cast3-file
  (interface "InstrTypes"
    (type-def "opcode" (enum-type "ADD" "SUB" "AND" "OR" "XOR" "SLT" "NOP"))
    (type-def "decoded_instr" (record-type
        (field "op" (ident "opcode"))
        (field "rs" (nat-sugar-type (int-lit 5)))
        (field "rt" (nat-sugar-type (int-lit 5)))
        (field "rd" (nat-sugar-type (int-lit 5)))
        (field "funct" (bits-type (int-lit 6)))))
    (func-forward "decode_instr"
      (formals (formal "word" - (bits-type (int-lit 32))))
      (ident "decoded_instr"))
    (type-opaque "T" (process-type
        (port "Instr" - (bits-type (int-lit 32)))
        (port "Opcode" + (ident "opcode"))
        (port "Rd" + (nat-sugar-type (int-lit 5))))))
  (module "InstrTypes" (exports "InstrTypes")
    (func-external "decode_instr"
      (formals (formal "word" - (bits-type (int-lit 32))))
      (ident "decoded_instr")
      (binding "m3" ""InstrDecodeM3.Decode""))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "w" (bits-type (int-lit 32))) (var-decl "d" (ident "decoded_instr")) (seq (recv (ident "Instr") (ident "w")) (assign (ident "d") (call "decode_instr" (ident "w"))) (send (ident "Opcode") (field-access (ident "d") "op")) (send (ident "Rd") (field-access (ident "d") "rd")))))))))))
