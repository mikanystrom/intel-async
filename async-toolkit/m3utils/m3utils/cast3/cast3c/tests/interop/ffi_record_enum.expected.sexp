(cast3-file
  (interface "InstrTypes"
    (type-def "opcode" (enum-type "ADD" "SUB" "AND" "OR" "XOR" "SLT" "NOP"))
    (type-def "decoded_instr" (record-type
        (field "op" (named-type "opcode"))
        (field "rs" (nat-sugar-type (int-lit 5)))
        (field "rt" (nat-sugar-type (int-lit 5)))
        (field "rd" (nat-sugar-type (int-lit 5)))
        (field "funct" (bits-type (int-lit 6)))))
    (func-forward "decode_instr"
      (formals (formal "word" - (bits-type (int-lit 32))))
      (named-type "decoded_instr"))
    (type-opaque "T" (process-type
        (port "Instr" - (bits-type (int-lit 32)))
        (port "Opcode" + (named-type "opcode"))
        (port "Rd" + (nat-sugar-type (int-lit 5))))))
  (module "InstrTypes" (exports "InstrTypes")
    (func-external "decode_instr"
      (formals (formal "word" - (bits-type (int-lit 32))))
      (named-type "decoded_instr")
      (binding "m3" ""InstrDecodeM3.Decode""))
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "w" (bits-type (int-lit 32))) (var-decl "d" (named-type "decoded_instr")) (chp-block (seq (recv (ident "Instr") (ident "w")) (assign (ident "d") (call (ident "decode_instr") (ident "w"))) (send (ident "Opcode") (field-access (ident "d") "op")) (send (ident "Rd") (field-access (ident "d") "rd")))))))))))
