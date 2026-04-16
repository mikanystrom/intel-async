(cast3-file
  (interface "MipsSeq"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "regname" (nat-type (int-lit 0) (int-lit 31)))
    (type-def "opfield" (bits-type (int-lit 6)))
    (type-def "regidx" (bits-type (int-lit 5)))
    (type-def "funct" (bits-type (int-lit 6)))
    (type-def "shamt" (bits-type (int-lit 5)))
    (type-def "jimm" (bits-type (int-lit 26)))
    (const-def "REG_MASK" (int-lit 31))
    (type-def "rtype_fields" (record-type
        (field "op" (named-type "opfield"))
        (field "rs" (named-type "regidx"))
        (field "rt" (named-type "regidx"))
        (field "rd" (named-type "regidx"))
        (field "sa" (named-type "shamt"))
        (field "fn" (named-type "funct"))))
    (type-def "itype_fields" (record-type
        (field "op" (named-type "opfield"))
        (field "rs" (named-type "regidx"))
        (field "rt" (named-type "regidx"))
        (field "imm" (bits-type (int-lit 16)))))
    (type-def "jtype_fields" (record-type
        (field "op" (named-type "opfield"))
        (field "target" (named-type "jimm"))))
    (type-def "opcode_enum" (enum-type "OP_SPECIAL" "OP_REGIMM" "OP_J" "OP_JAL" "OP_BEQ" "OP_BNE" "OP_BLEZ" "OP_BGTZ" "OP_ADDI" "OP_ADDIU" "OP_SLTI" "OP_SLTIU" "OP_ANDI" "OP_ORI" "OP_XORI" "OP_LUI" "OP_COP0" "OP_LB" "OP_LH" "OP_LW" "OP_LBU" "OP_LHU" "OP_SB" "OP_SH" "OP_SW"))
    (type-def "opcode_repr" (represents-type (named-type "opcode_enum") (encoding-explicit ("OP_SPECIAL" 0) ("OP_REGIMM" 1) ("OP_J" 2) ("OP_JAL" 3) ("OP_BEQ" 4) ("OP_BNE" 5) ("OP_BLEZ" 6) ("OP_BGTZ" 7) ("OP_ADDI" 8) ("OP_ADDIU" 9) ("OP_SLTI" 10) ("OP_SLTIU" 11) ("OP_ANDI" 12) ("OP_ORI" 13) ("OP_XORI" 14) ("OP_LUI" 15) ("OP_COP0" 16) ("OP_LB" 32) ("OP_LH" 33) ("OP_LW" 35) ("OP_LBU" 36) ("OP_LHU" 37) ("OP_SB" 40) ("OP_SH" 41) ("OP_SW" 43))))
    (type-def "funct_enum" (enum-type "FN_SLL" "FN_SRL" "FN_SRA" "FN_SLLV" "FN_SRLV" "FN_SRAV" "FN_JR" "FN_JALR" "FN_SYSCALL" "FN_BREAK" "FN_MFHI" "FN_MTHI" "FN_MFLO" "FN_MTLO" "FN_MULT" "FN_MULTU" "FN_DIV" "FN_DIVU" "FN_ADD" "FN_ADDU" "FN_SUB" "FN_SUBU" "FN_AND" "FN_OR" "FN_XOR" "FN_NOR" "FN_SLT" "FN_SLTU"))
    (type-def "funct_repr" (represents-type (named-type "funct_enum") (encoding-explicit ("FN_SLL" 0) ("FN_SRL" 2) ("FN_SRA" 3) ("FN_SLLV" 4) ("FN_SRLV" 6) ("FN_SRAV" 7) ("FN_JR" 8) ("FN_JALR" 9) ("FN_SYSCALL" 12) ("FN_BREAK" 13) ("FN_MFHI" 16) ("FN_MTHI" 17) ("FN_MFLO" 18) ("FN_MTLO" 19) ("FN_MULT" 24) ("FN_MULTU" 25) ("FN_DIV" 26) ("FN_DIVU" 27) ("FN_ADD" 32) ("FN_ADDU" 33) ("FN_SUB" 34) ("FN_SUBU" 35) ("FN_AND" 36) ("FN_OR" 37) ("FN_XOR" 38) ("FN_NOR" 39) ("FN_SLT" 42) ("FN_SLTU" 43))))
    (type-def "regimm_rt_enum" (enum-type "RT_BLTZ" "RT_BGEZ" "RT_BLTZAL" "RT_BGEZAL"))
    (type-def "regimm_rt_repr" (represents-type (named-type "regimm_rt_enum") (encoding-explicit ("RT_BLTZ" 0) ("RT_BGEZ" 1) ("RT_BLTZAL" 16) ("RT_BGEZAL" 17))))
    (type-def "cop0_rs_enum" (enum-type "COP0_MFC0" "COP0_MTC0" "COP0_RFE"))
    (type-def "cop0_rs_repr" (represents-type (named-type "cop0_rs_enum") (encoding-explicit ("COP0_MFC0" 0) ("COP0_MTC0" 4) ("COP0_RFE" 16))))
    (type-def "cp0_reg_enum" (enum-type "CP0_STATUS" "CP0_CAUSE" "CP0_EPC"))
    (type-def "cp0_reg_repr" (represents-type (named-type "cp0_reg_enum") (encoding-explicit ("CP0_STATUS" 12) ("CP0_CAUSE" 13) ("CP0_EPC" 14))))
    (type-def "exception_enum" (enum-type "EXC_ADEL" "EXC_ADES" "EXC_SYSCALL" "EXC_BREAK" "EXC_RI" "EXC_OVF"))
    (type-def "exception_repr" (represents-type (named-type "exception_enum") (encoding-explicit ("EXC_ADEL" 4) ("EXC_ADES" 5) ("EXC_SYSCALL" 8) ("EXC_BREAK" 9) ("EXC_RI" 10) ("EXC_OVF" 12))))
    (type-def "syscall_enum" (enum-type "SYS_PRINT_INT" "SYS_EXIT"))
    (type-def "syscall_repr" (represents-type (named-type "syscall_enum") (encoding-explicit ("SYS_PRINT_INT" 1) ("SYS_EXIT" 10))))
    (type-def "mem_op_enum" (enum-type "MEM_NONE" "MEM_LB" "MEM_LBU" "MEM_LH" "MEM_LHU" "MEM_LW" "MEM_SB" "MEM_SH" "MEM_SW"))
    (type-def "mem_op_repr" (represents-type (named-type "mem_op_enum") (encoding-explicit ("MEM_NONE" 0) ("MEM_LB" 1) ("MEM_LBU" 2) ("MEM_LH" 3) ("MEM_LHU" 4) ("MEM_LW" 5) ("MEM_SB" 6) ("MEM_SH" 7) ("MEM_SW" 8))))
    (const-def "EXC_VECTOR" (int-lit 2147483776))
    (const-def "HALT_SENTINEL" (int-lit 3735928559))
    (const-def "MASK32" (int-lit 4294967295))
    (const-def "SIGN32" (int-lit 2147483648))
    (func-def "sign_ext16"
      (formals (formal "x"  (bits-type (int-lit 32))))
      (bits-type (int-lit 32))
      (det-sel
        (guard (ne (bit-and (ident "x") (int-lit 32768)) (int-lit 0))
          (assign (ident "sign_ext16") (bit-or (ident "x") (int-lit 4294901760))))
        (guard (eq (bit-and (ident "x") (int-lit 32768)) (int-lit 0))
          (assign (ident "sign_ext16") (bit-and (ident "x") (int-lit 65535))))))
    (func-def "sign_ext8"
      (formals (formal "x"  (bits-type (int-lit 32))))
      (bits-type (int-lit 32))
      (det-sel
        (guard (ne (bit-and (ident "x") (int-lit 128)) (int-lit 0))
          (assign (ident "sign_ext8") (bit-or (ident "x") (int-lit 4294967040))))
        (guard (eq (bit-and (ident "x") (int-lit 128)) (int-lit 0))
          (assign (ident "sign_ext8") (bit-and (ident "x") (int-lit 255))))))
    (func-def "signed_lt"
      (formals (formal "a"  (nat-unbounded)) (formal "b"  (nat-unbounded)))
      (nat-unbounded)
      (det-sel
                (guard (&& (ge (ident "a") (ident "SIGN32")) (lt (ident "b") (ident "SIGN32")))
                  (assign (ident "signed_lt") (int-lit 1)))
                (guard (&& (lt (ident "a") (ident "SIGN32")) (ge (ident "b") (ident "SIGN32")))
                  (assign (ident "signed_lt") (int-lit 0)))
                (guard (lt (ident "a") (ident "b"))
                  (assign (ident "signed_lt") (int-lit 1)))
                (else-guard
                  (assign (ident "signed_lt") (int-lit 0)))))
    (func-def "arith_shr"
      (formals (formal "x"  (nat-unbounded)) (formal "amt"  (nat-unbounded)))
      (nat-unbounded)
      (det-sel
                (guard (ge (ident "x") (ident "SIGN32"))
                  (assign (ident "arith_shr") (bit-and (bit-or (rshift (ident "x") (ident "amt")) (lshift (ident "MASK32") (sub (int-lit 32) (ident "amt")))) (ident "MASK32"))))
                (else-guard
                  (assign (ident "arith_shr") (rshift (ident "x") (ident "amt"))))))
    (func-def "add_overflows"
      (formals (formal "a"  (nat-unbounded)) (formal "b"  (nat-unbounded)))
      (bool-type)
      (seq (var-decl "sum" (nat-unbounded)) (assign (ident "sum") (bit-and (add (ident "a") (ident "b")) (ident "MASK32"))) (det-sel
                (guard (&& (&& (ge (ident "a") (ident "SIGN32")) (ge (ident "b") (ident "SIGN32"))) (lt (ident "sum") (ident "SIGN32")))
                  (assign (ident "add_overflows") (bool-lit #t)))
                (guard (&& (&& (lt (ident "a") (ident "SIGN32")) (lt (ident "b") (ident "SIGN32"))) (ge (ident "sum") (ident "SIGN32")))
                  (assign (ident "add_overflows") (bool-lit #t)))
                (else-guard
                  (assign (ident "add_overflows") (bool-lit #f))))))
    (func-def "sub_overflows"
      (formals (formal "a"  (nat-unbounded)) (formal "b"  (nat-unbounded)))
      (bool-type)
      (assign (ident "sub_overflows") (call "add_overflows" (ident "a") (bit-and (sub (int-lit 0) (ident "b")) (ident "MASK32")))))
    (type-opaque "T" (process-type
        (port "LoadAddr" + (named-type "word"))
        (port "LoadData" - (named-type "word"))
        (port "Result" + (named-type "word")))))
  (module "MipsSeq" (exports "MipsSeq")
    (reveal "T" (process
      (chp
        (seq (var-decl "reg" (array-type (int-lit 0) (int-lit 31) (bits-type (int-lit 32)))) (var-decl "mem" (array-type (int-lit 0) (int-lit 65535) (bits-type (int-lit 8)))) (var-decl "pc" (bits-type (int-lit 32))) (var-decl "hi" (bits-type (int-lit 32))) (var-decl "lo" (bits-type (int-lit 32))) (var-decl "cp0" (array-type (int-lit 0) (int-lit 31) (bits-type (int-lit 32)))) (var-decl "instr" (bits-type (int-lit 32))) (var-decl "rf" (named-type "rtype_fields")) (var-decl "itf" (named-type "itype_fields")) (var-decl "jtf" (named-type "jtype_fields")) (var-decl "op" (named-type "opfield")) (var-decl "rs" (named-type "regidx")) (var-decl "rt" (named-type "regidx")) (var-decl "rd" (named-type "regidx")) (var-decl "shamt_v" (named-type "shamt")) (var-decl "funct_v" (named-type "funct")) (var-decl "jtarget" (named-type "jimm")) (var-decl "imm" (bits-type (int-lit 32))) (var-decl "raw_imm16" (bits-type (int-lit 32))) (var-decl "result" (bits-type (int-lit 32))) (var-decl "dest" (bits-type (int-lit 5))) (var-decl "reg_write" (bits-type (int-lit 1))) (var-decl "memop" (bits-type (int-lit 4))) (var-decl "addr" (bits-type (int-lit 32))) (var-decl "taken" (bits-type (int-lit 1))) (var-decl "target" (bits-type (int-lit 32))) (var-decl "hi_new" (bits-type (int-lit 32))) (var-decl "lo_new" (bits-type (int-lit 32))) (var-decl "hilo_wr" (bits-type (int-lit 1))) (var-decl "exc_code" (nat-unbounded)) (var-decl "prod" (bits-type (int-lit 64))) (var-decl "branch_pending" (bool-type)) (var-decl "branch_target" (bits-type (int-lit 32))) (var-decl "in_delay_slot" (bool-type)) (var-decl "running" (bool-type)) (assign (ident "pc") (int-lit 0)) (assign (ident "hi") (int-lit 0)) (assign (ident "lo") (int-lit 0)) (assign (array-access (ident "reg") (int-lit 0)) (int-lit 0)) (assign (array-access (ident "cp0") (ident "CP0_STATUS")) (int-lit 0)) (assign (array-access (ident "cp0") (ident "CP0_CAUSE")) (int-lit 0)) (assign (array-access (ident "cp0") (ident "CP0_EPC")) (int-lit 0)) (assign (ident "branch_pending") (bool-lit #f)) (assign (ident "running") (bool-lit #t)) (loop
          (sel
                (guard (eq (ident "running") (bool-lit #t))
                  (seq (assign (ident "in_delay_slot") (ident "branch_pending")) (simple-if
                (guard (eq (ident "branch_pending") (bool-lit #t))
                  (assign (ident "branch_pending") (bool-lit #f)))) (send (ident "LoadAddr") (ident "pc")) (recv (ident "LoadData") (ident "instr")) (assign (ident "rf") (unpack (ident "instr"))) (assign (ident "itf") (unpack (ident "instr"))) (assign (ident "jtf") (unpack (ident "instr"))) (assign (ident "op") (field-access (ident "rf") "op")) (assign (ident "rs") (field-access (ident "rf") "rs")) (assign (ident "rt") (field-access (ident "rf") "rt")) (assign (ident "rd") (field-access (ident "rf") "rd")) (assign (ident "shamt_v") (field-access (ident "rf") "sa")) (assign (ident "funct_v") (field-access (ident "rf") "fn")) (assign (ident "jtarget") (field-access (ident "jtf") "target")) (assign (ident "raw_imm16") (field-access (ident "itf") "imm")) (assign (ident "imm") (call "sign_ext16" (ident "raw_imm16"))) (assign (ident "result") (int-lit 0)) (assign (ident "dest") (int-lit 0)) (assign (ident "reg_write") (int-lit 0)) (assign (ident "memop") (ident "MEM_NONE")) (assign (ident "exc_code") (int-lit 0)) (assign (ident "taken") (int-lit 0)) (assign (ident "target") (int-lit 0)) (assign (ident "hi_new") (ident "hi")) (assign (ident "lo_new") (ident "lo")) (assign (ident "hilo_wr") (int-lit 0)) (det-sel
                (guard (eq (ident "op") (ident "OP_SPECIAL"))
                  (det-sel
                (guard (eq (ident "funct_v") (ident "FN_SLL"))
                  (seq (assign (ident "result") (bit-and (lshift (array-access (ident "reg") (ident "rt")) (ident "shamt_v")) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SRL"))
                  (seq (assign (ident "result") (rshift (array-access (ident "reg") (ident "rt")) (ident "shamt_v"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SRA"))
                  (seq (assign (ident "result") (call "arith_shr" (array-access (ident "reg") (ident "rt")) (ident "shamt_v"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SLLV"))
                  (seq (assign (ident "result") (bit-and (lshift (array-access (ident "reg") (ident "rt")) (bit-and (array-access (ident "reg") (ident "rs")) (ident "REG_MASK"))) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SRLV"))
                  (seq (assign (ident "result") (rshift (array-access (ident "reg") (ident "rt")) (bit-and (array-access (ident "reg") (ident "rs")) (ident "REG_MASK")))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SRAV"))
                  (seq (assign (ident "result") (call "arith_shr" (array-access (ident "reg") (ident "rt")) (bit-and (array-access (ident "reg") (ident "rs")) (ident "REG_MASK")))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_JR"))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (array-access (ident "reg") (ident "rs")))))
                (guard (eq (ident "funct_v") (ident "FN_JALR"))
                  (seq (assign (ident "result") (add (ident "pc") (int-lit 8))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1)) (assign (ident "taken") (int-lit 1)) (assign (ident "target") (array-access (ident "reg") (ident "rs")))))
                (guard (eq (ident "funct_v") (ident "FN_SYSCALL"))
                  (assign (ident "exc_code") (ident "EXC_SYSCALL")))
                (guard (eq (ident "funct_v") (ident "FN_BREAK"))
                  (assign (ident "exc_code") (ident "EXC_BREAK")))
                (guard (eq (ident "funct_v") (ident "FN_MFHI"))
                  (seq (assign (ident "result") (ident "hi")) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_MTHI"))
                  (seq (assign (ident "hi_new") (array-access (ident "reg") (ident "rs"))) (assign (ident "hilo_wr") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_MFLO"))
                  (seq (assign (ident "result") (ident "lo")) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_MTLO"))
                  (seq (assign (ident "lo_new") (array-access (ident "reg") (ident "rs"))) (assign (ident "hilo_wr") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_MULT"))
                  (seq (assign (ident "prod") (mul (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "lo_new") (bit-and (ident "prod") (ident "MASK32"))) (assign (ident "hi_new") (bit-and (rshift (ident "prod") (int-lit 32)) (ident "MASK32"))) (assign (ident "hilo_wr") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_MULTU"))
                  (seq (assign (ident "prod") (mul (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "lo_new") (bit-and (ident "prod") (ident "MASK32"))) (assign (ident "hi_new") (bit-and (rshift (ident "prod") (int-lit 32)) (ident "MASK32"))) (assign (ident "hilo_wr") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_DIV"))
                  (det-sel
                (guard (ne (array-access (ident "reg") (ident "rt")) (int-lit 0))
                  (seq (assign (ident "lo_new") (div (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "hi_new") (mod (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "hilo_wr") (int-lit 1))))
                (else-guard
                  (skip))))
                (guard (eq (ident "funct_v") (ident "FN_DIVU"))
                  (det-sel
                (guard (ne (array-access (ident "reg") (ident "rt")) (int-lit 0))
                  (seq (assign (ident "lo_new") (div (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "hi_new") (mod (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "hilo_wr") (int-lit 1))))
                (else-guard
                  (skip))))
                (guard (eq (ident "funct_v") (ident "FN_ADD"))
                  (det-sel
                (guard (eq (call "add_overflows" (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (bool-lit #t))
                  (assign (ident "exc_code") (ident "EXC_OVF")))
                (else-guard
                  (seq (assign (ident "result") (bit-and (add (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))))
                (guard (eq (ident "funct_v") (ident "FN_ADDU"))
                  (seq (assign (ident "result") (bit-and (add (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SUB"))
                  (det-sel
                (guard (eq (call "sub_overflows" (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (bool-lit #t))
                  (assign (ident "exc_code") (ident "EXC_OVF")))
                (else-guard
                  (seq (assign (ident "result") (bit-and (sub (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))))
                (guard (eq (ident "funct_v") (ident "FN_SUBU"))
                  (seq (assign (ident "result") (bit-and (sub (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_AND"))
                  (seq (assign (ident "result") (bit-and (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_OR"))
                  (seq (assign (ident "result") (bit-or (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_XOR"))
                  (seq (assign (ident "result") (bit-xor (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_NOR"))
                  (seq (assign (ident "result") (bit-xor (bit-or (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt"))) (ident "MASK32"))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SLT"))
                  (seq (assign (ident "result") (call "signed_lt" (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "funct_v") (ident "FN_SLTU"))
                  (seq (det-sel
                (guard (lt (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))
                  (assign (ident "result") (int-lit 1)))
                (else-guard
                  (assign (ident "result") (int-lit 0)))) (assign (ident "dest") (ident "rd")) (assign (ident "reg_write") (int-lit 1))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI")))))
                (guard (&& (ge (ident "op") (ident "OP_ADDI")) (le (ident "op") (ident "OP_LUI")))
                  (det-sel
                (guard (eq (ident "op") (ident "OP_ADDI"))
                  (det-sel
                (guard (eq (call "add_overflows" (array-access (ident "reg") (ident "rs")) (ident "imm")) (bool-lit #t))
                  (assign (ident "exc_code") (ident "EXC_OVF")))
                (else-guard
                  (seq (assign (ident "result") (bit-and (add (array-access (ident "reg") (ident "rs")) (ident "imm")) (ident "MASK32"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))))
                (guard (eq (ident "op") (ident "OP_ADDIU"))
                  (seq (assign (ident "result") (bit-and (add (array-access (ident "reg") (ident "rs")) (ident "imm")) (ident "MASK32"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_SLTI"))
                  (seq (assign (ident "result") (call "signed_lt" (array-access (ident "reg") (ident "rs")) (ident "imm"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_SLTIU"))
                  (seq (det-sel
                (guard (lt (array-access (ident "reg") (ident "rs")) (ident "imm"))
                  (assign (ident "result") (int-lit 1)))
                (else-guard
                  (assign (ident "result") (int-lit 0)))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_ANDI"))
                  (seq (assign (ident "result") (bit-and (array-access (ident "reg") (ident "rs")) (ident "raw_imm16"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_ORI"))
                  (seq (assign (ident "result") (bit-or (array-access (ident "reg") (ident "rs")) (ident "raw_imm16"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_XORI"))
                  (seq (assign (ident "result") (bit-xor (array-access (ident "reg") (ident "rs")) (ident "raw_imm16"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_LUI"))
                  (seq (assign (ident "result") (bit-and (lshift (ident "raw_imm16") (int-lit 16)) (ident "MASK32"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI")))))
                (guard (&& (ge (ident "op") (ident "OP_REGIMM")) (le (ident "op") (ident "OP_BGTZ")))
                  (seq (var-decl "branch_off" (bits-type (int-lit 32))) (assign (ident "branch_off") (add (add (ident "pc") (int-lit 4)) (lshift (ident "imm") (int-lit 2)))) (det-sel
                (guard (eq (ident "op") (ident "OP_REGIMM"))
                  (det-sel
                (guard (eq (ident "rt") (ident "RT_BLTZ"))
                  (simple-if
                (guard (ge (array-access (ident "reg") (ident "rs")) (ident "SIGN32"))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off"))))))
                (guard (eq (ident "rt") (ident "RT_BGEZ"))
                  (simple-if
                (guard (lt (array-access (ident "reg") (ident "rs")) (ident "SIGN32"))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off"))))))
                (guard (eq (ident "rt") (ident "RT_BLTZAL"))
                  (seq (assign (ident "result") (add (ident "pc") (int-lit 8))) (assign (ident "dest") (int-lit 31)) (assign (ident "reg_write") (int-lit 1)) (simple-if
                (guard (ge (array-access (ident "reg") (ident "rs")) (ident "SIGN32"))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off")))))))
                (guard (eq (ident "rt") (ident "RT_BGEZAL"))
                  (seq (assign (ident "result") (add (ident "pc") (int-lit 8))) (assign (ident "dest") (int-lit 31)) (assign (ident "reg_write") (int-lit 1)) (simple-if
                (guard (lt (array-access (ident "reg") (ident "rs")) (ident "SIGN32"))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off")))))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI")))))
                (guard (eq (ident "op") (ident "OP_J"))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (bit-or (bit-and (add (ident "pc") (int-lit 4)) (int-lit 4026531840)) (lshift (ident "jtarget") (int-lit 2))))))
                (guard (eq (ident "op") (ident "OP_JAL"))
                  (seq (assign (ident "result") (add (ident "pc") (int-lit 8))) (assign (ident "dest") (int-lit 31)) (assign (ident "reg_write") (int-lit 1)) (assign (ident "taken") (int-lit 1)) (assign (ident "target") (bit-or (bit-and (add (ident "pc") (int-lit 4)) (int-lit 4026531840)) (lshift (ident "jtarget") (int-lit 2))))))
                (guard (eq (ident "op") (ident "OP_BEQ"))
                  (simple-if
                (guard (eq (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off"))))))
                (guard (eq (ident "op") (ident "OP_BNE"))
                  (simple-if
                (guard (ne (array-access (ident "reg") (ident "rs")) (array-access (ident "reg") (ident "rt")))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off"))))))
                (guard (eq (ident "op") (ident "OP_BLEZ"))
                  (simple-if
                (guard (|| (eq (array-access (ident "reg") (ident "rs")) (int-lit 0)) (ge (array-access (ident "reg") (ident "rs")) (ident "SIGN32")))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off"))))))
                (guard (eq (ident "op") (ident "OP_BGTZ"))
                  (simple-if
                (guard (&& (ne (array-access (ident "reg") (ident "rs")) (int-lit 0)) (lt (array-access (ident "reg") (ident "rs")) (ident "SIGN32")))
                  (seq (assign (ident "taken") (int-lit 1)) (assign (ident "target") (ident "branch_off"))))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI"))))))
                (guard (eq (ident "op") (ident "OP_COP0"))
                  (det-sel
                (guard (eq (ident "rs") (ident "COP0_MFC0"))
                  (seq (assign (ident "result") (array-access (ident "cp0") (ident "rd"))) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "rs") (ident "COP0_MTC0"))
                  (assign (array-access (ident "cp0") (ident "rd")) (array-access (ident "reg") (ident "rt"))))
                (guard (eq (ident "funct_v") (ident "COP0_RFE"))
                  (assign (array-access (ident "cp0") (ident "CP0_STATUS")) (bit-or (bit-and (array-access (ident "cp0") (ident "CP0_STATUS")) (int-lit 4294967232)) (bit-and (rshift (array-access (ident "cp0") (ident "CP0_STATUS")) (int-lit 2)) (int-lit 15)))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI")))))
                (guard (&& (ge (ident "op") (ident "OP_LB")) (le (ident "op") (ident "OP_SW")))
                  (seq (assign (ident "addr") (bit-and (add (array-access (ident "reg") (ident "rs")) (ident "imm")) (ident "MASK32"))) (det-sel
                (guard (eq (ident "op") (ident "OP_LB"))
                  (seq (assign (ident "memop") (ident "MEM_LB")) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_LH"))
                  (det-sel
                (guard (ne (bit-and (ident "addr") (int-lit 1)) (int-lit 0))
                  (assign (ident "exc_code") (ident "EXC_ADEL")))
                (else-guard
                  (seq (assign (ident "memop") (ident "MEM_LH")) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))))
                (guard (eq (ident "op") (ident "OP_LW"))
                  (det-sel
                (guard (ne (bit-and (ident "addr") (int-lit 3)) (int-lit 0))
                  (assign (ident "exc_code") (ident "EXC_ADEL")))
                (else-guard
                  (seq (assign (ident "memop") (ident "MEM_LW")) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))))
                (guard (eq (ident "op") (ident "OP_LBU"))
                  (seq (assign (ident "memop") (ident "MEM_LBU")) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))
                (guard (eq (ident "op") (ident "OP_LHU"))
                  (det-sel
                (guard (ne (bit-and (ident "addr") (int-lit 1)) (int-lit 0))
                  (assign (ident "exc_code") (ident "EXC_ADEL")))
                (else-guard
                  (seq (assign (ident "memop") (ident "MEM_LHU")) (assign (ident "dest") (ident "rt")) (assign (ident "reg_write") (int-lit 1))))))
                (guard (eq (ident "op") (ident "OP_SB"))
                  (assign (ident "memop") (ident "MEM_SB")))
                (guard (eq (ident "op") (ident "OP_SH"))
                  (det-sel
                (guard (ne (bit-and (ident "addr") (int-lit 1)) (int-lit 0))
                  (assign (ident "exc_code") (ident "EXC_ADES")))
                (else-guard
                  (assign (ident "memop") (ident "MEM_SH")))))
                (guard (eq (ident "op") (ident "OP_SW"))
                  (det-sel
                (guard (ne (bit-and (ident "addr") (int-lit 3)) (int-lit 0))
                  (assign (ident "exc_code") (ident "EXC_ADES")))
                (else-guard
                  (assign (ident "memop") (ident "MEM_SW")))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI"))))))
                (else-guard
                  (assign (ident "exc_code") (ident "EXC_RI")))) (simple-if
                (guard (ne (ident "taken") (int-lit 0))
                  (seq (assign (ident "branch_pending") (bool-lit #t)) (assign (ident "branch_target") (ident "target"))))) (det-sel
                (guard (eq (ident "exc_code") (ident "EXC_SYSCALL"))
                  (det-sel
                (guard (eq (array-access (ident "reg") (int-lit 2)) (ident "SYS_PRINT_INT"))
                  (seq (send (ident "Result") (array-access (ident "reg") (int-lit 4))) (det-sel
                (guard (eq (ident "in_delay_slot") (bool-lit #t))
                  (assign (ident "pc") (ident "branch_target")))
                (else-guard
                  (assign (ident "pc") (add (ident "pc") (int-lit 4)))))))
                (guard (eq (array-access (ident "reg") (int-lit 2)) (ident "SYS_EXIT"))
                  (seq (send (ident "Result") (ident "HALT_SENTINEL")) (assign (ident "running") (bool-lit #f))))
                (else-guard
                  (det-sel
                (guard (eq (ident "in_delay_slot") (bool-lit #t))
                  (assign (ident "pc") (ident "branch_target")))
                (else-guard
                  (assign (ident "pc") (add (ident "pc") (int-lit 4))))))))
                (guard (&& (ne (ident "exc_code") (int-lit 0)) (ne (ident "exc_code") (ident "EXC_SYSCALL")))
                  (seq (det-sel
                (guard (eq (ident "in_delay_slot") (bool-lit #t))
                  (assign (array-access (ident "cp0") (ident "CP0_EPC")) (sub (ident "pc") (int-lit 4))))
                (else-guard
                  (assign (array-access (ident "cp0") (ident "CP0_EPC")) (ident "pc")))) (assign (array-access (ident "cp0") (ident "CP0_CAUSE")) (lshift (ident "exc_code") (int-lit 2))) (simple-if
                (guard (eq (ident "in_delay_slot") (bool-lit #t))
                  (assign (array-access (ident "cp0") (ident "CP0_CAUSE")) (bit-or (array-access (ident "cp0") (ident "CP0_CAUSE")) (ident "SIGN32"))))) (assign (array-access (ident "cp0") (ident "CP0_STATUS")) (bit-or (bit-and (array-access (ident "cp0") (ident "CP0_STATUS")) (int-lit 4294967232)) (bit-and (lshift (array-access (ident "cp0") (ident "CP0_STATUS")) (int-lit 2)) (int-lit 60)))) (assign (ident "reg_write") (int-lit 0)) (assign (ident "memop") (ident "MEM_NONE")) (simple-if
                (guard (eq (ident "branch_pending") (bool-lit #t))
                  (assign (ident "branch_pending") (bool-lit #f)))) (assign (ident "pc") (ident "EXC_VECTOR"))))
                (else-guard
                  (seq (det-sel
                (guard (eq (ident "memop") (ident "MEM_NONE"))
                  (skip))
                (guard (&& (ge (ident "memop") (ident "MEM_LB")) (le (ident "memop") (ident "MEM_LW")))
                  (det-sel
                (guard (eq (ident "memop") (ident "MEM_LB"))
                  (assign (ident "result") (call "sign_ext8" (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535))))))
                (guard (eq (ident "memop") (ident "MEM_LBU"))
                  (assign (ident "result") (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535)))))
                (guard (eq (ident "memop") (ident "MEM_LH"))
                  (seq (var-decl "tmp" (bits-type (int-lit 32))) (assign (ident "tmp") (bit-or (lshift (array-access (ident "mem") (bit-and (add (ident "addr") (int-lit 1)) (int-lit 65535))) (int-lit 8)) (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535))))) (det-sel
                (guard (ge (ident "tmp") (int-lit 32768))
                  (assign (ident "result") (bit-or (ident "tmp") (int-lit 4294901760))))
                (else-guard
                  (assign (ident "result") (ident "tmp"))))))
                (guard (eq (ident "memop") (ident "MEM_LHU"))
                  (assign (ident "result") (bit-or (lshift (array-access (ident "mem") (bit-and (add (ident "addr") (int-lit 1)) (int-lit 65535))) (int-lit 8)) (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535))))))
                (guard (eq (ident "memop") (ident "MEM_LW"))
                  (assign (ident "result") (bit-or (bit-or (bit-or (lshift (array-access (ident "mem") (bit-and (add (ident "addr") (int-lit 3)) (int-lit 65535))) (int-lit 24)) (lshift (array-access (ident "mem") (bit-and (add (ident "addr") (int-lit 2)) (int-lit 65535))) (int-lit 16))) (lshift (array-access (ident "mem") (bit-and (add (ident "addr") (int-lit 1)) (int-lit 65535))) (int-lit 8))) (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535))))))
                (else-guard
                  (skip))))
                (guard (eq (ident "memop") (ident "MEM_SB"))
                  (seq (assign (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535))) (bit-and (array-access (ident "reg") (ident "rt")) (int-lit 255))) (assign (ident "reg_write") (int-lit 0))))
                (guard (eq (ident "memop") (ident "MEM_SH"))
                  (seq (assign (array-access (ident "mem") (bit-and (ident "addr") (int-lit 65535))) (bit-and (array-access (ident "reg") (ident "rt")) (int-lit 255))) (assign (array-access (ident "mem") (bit-and (add (ident "addr") (int-lit 1)) (int-lit 65535))) (bit-and (rshift (array-access (ident "reg") (ident "rt")) (int-lit 8)) (int-lit 255))) (assign (ident "reg_write") (int-lit 0))))
                (guard (eq (ident "memop") (ident "MEM_SW"))
                  (seq (var-decl "a" (bits-type (int-lit 32))) (assign (ident "a") (bit-and (ident "addr") (int-lit 65532))) (assign (array-access (ident "mem") (ident "a")) (bit-and (array-access (ident "reg") (ident "rt")) (int-lit 255))) (assign (array-access (ident "mem") (add (ident "a") (int-lit 1))) (bit-and (rshift (array-access (ident "reg") (ident "rt")) (int-lit 8)) (int-lit 255))) (assign (array-access (ident "mem") (add (ident "a") (int-lit 2))) (bit-and (rshift (array-access (ident "reg") (ident "rt")) (int-lit 16)) (int-lit 255))) (assign (array-access (ident "mem") (add (ident "a") (int-lit 3))) (bit-and (rshift (array-access (ident "reg") (ident "rt")) (int-lit 24)) (int-lit 255))) (assign (ident "reg_write") (int-lit 0))))
                (else-guard
                  (skip))) (simple-if
                (guard (&& (ne (ident "reg_write") (int-lit 0)) (ne (ident "dest") (int-lit 0)))
                  (assign (array-access (ident "reg") (ident "dest")) (ident "result")))) (simple-if
                (guard (ne (ident "hilo_wr") (int-lit 0))
                  (seq (assign (ident "hi") (ident "hi_new")) (assign (ident "lo") (ident "lo_new"))))) (det-sel
                (guard (eq (ident "in_delay_slot") (bool-lit #t))
                  (assign (ident "pc") (ident "branch_target")))
                (else-guard
                  (assign (ident "pc") (add (ident "pc") (int-lit 4))))))))))))))))))
