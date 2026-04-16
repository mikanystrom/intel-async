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
    (const-def "OP_SPECIAL" (int-lit 0))
    (const-def "OP_REGIMM" (int-lit 1))
    (const-def "OP_J" (int-lit 2))
    (const-def "OP_JAL" (int-lit 3))
    (const-def "OP_BEQ" (int-lit 4))
    (const-def "OP_BNE" (int-lit 5))
    (const-def "OP_BLEZ" (int-lit 6))
    (const-def "OP_BGTZ" (int-lit 7))
    (const-def "OP_ADDI" (int-lit 8))
    (const-def "OP_ADDIU" (int-lit 9))
    (const-def "OP_SLTI" (int-lit 10))
    (const-def "OP_SLTIU" (int-lit 11))
    (const-def "OP_ANDI" (int-lit 12))
    (const-def "OP_ORI" (int-lit 13))
    (const-def "OP_XORI" (int-lit 14))
    (const-def "OP_LUI" (int-lit 15))
    (const-def "OP_COP0" (int-lit 16))
    (const-def "OP_LB" (int-lit 32))
    (const-def "OP_LH" (int-lit 33))
    (const-def "OP_LW" (int-lit 35))
    (const-def "OP_LBU" (int-lit 36))
    (const-def "OP_LHU" (int-lit 37))
    (const-def "OP_SB" (int-lit 40))
    (const-def "OP_SH" (int-lit 41))
    (const-def "OP_SW" (int-lit 43))
    (const-def "FN_SLL" (int-lit 0))
    (const-def "FN_SRL" (int-lit 2))
    (const-def "FN_SRA" (int-lit 3))
    (const-def "FN_SLLV" (int-lit 4))
    (const-def "FN_SRLV" (int-lit 6))
    (const-def "FN_SRAV" (int-lit 7))
    (const-def "FN_JR" (int-lit 8))
    (const-def "FN_JALR" (int-lit 9))
    (const-def "FN_SYSCALL" (int-lit 12))
    (const-def "FN_BREAK" (int-lit 13))
    (const-def "FN_MFHI" (int-lit 16))
    (const-def "FN_MTHI" (int-lit 17))
    (const-def "FN_MFLO" (int-lit 18))
    (const-def "FN_MTLO" (int-lit 19))
    (const-def "FN_MULT" (int-lit 24))
    (const-def "FN_MULTU" (int-lit 25))
    (const-def "FN_DIV" (int-lit 26))
    (const-def "FN_DIVU" (int-lit 27))
    (const-def "FN_ADD" (int-lit 32))
    (const-def "FN_ADDU" (int-lit 33))
    (const-def "FN_SUB" (int-lit 34))
    (const-def "FN_SUBU" (int-lit 35))
    (const-def "FN_AND" (int-lit 36))
    (const-def "FN_OR" (int-lit 37))
    (const-def "FN_XOR" (int-lit 38))
    (const-def "FN_NOR" (int-lit 39))
    (const-def "FN_SLT" (int-lit 42))
    (const-def "FN_SLTU" (int-lit 43))
    (const-def "RT_BLTZ" (int-lit 0))
    (const-def "RT_BGEZ" (int-lit 1))
    (const-def "RT_BLTZAL" (int-lit 16))
    (const-def "RT_BGEZAL" (int-lit 17))
    (const-def "COP0_MFC0" (int-lit 0))
    (const-def "COP0_MTC0" (int-lit 4))
    (const-def "COP0_RFE" (int-lit 16))
    (const-def "CP0_STATUS" (int-lit 12))
    (const-def "CP0_CAUSE" (int-lit 13))
    (const-def "CP0_EPC" (int-lit 14))
    (const-def "EXC_ADEL" (int-lit 4))
    (const-def "EXC_ADES" (int-lit 5))
    (const-def "EXC_SYSCALL" (int-lit 8))
    (const-def "EXC_BREAK" (int-lit 9))
    (const-def "EXC_RI" (int-lit 10))
    (const-def "EXC_OVF" (int-lit 12))
    (const-def "EXC_VECTOR" (int-lit 2147483776))
    (const-def "SYS_PRINT_INT" (int-lit 1))
    (const-def "SYS_EXIT" (int-lit 10))
    (const-def "HALT_SENTINEL" (int-lit 3735928559))
    (const-def "MEM_NONE" (int-lit 0))
    (const-def "MEM_LB" (int-lit 1))
    (const-def "MEM_LBU" (int-lit 2))
    (const-def "MEM_LH" (int-lit 3))
    (const-def "MEM_LHU" (int-lit 4))
    (const-def "MEM_LW" (int-lit 5))
    (const-def "MEM_SB" (int-lit 6))
    (const-def "MEM_SH" (int-lit 7))
    (const-def "MEM_SW" (int-lit 8))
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
