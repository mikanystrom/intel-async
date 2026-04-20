(cast3-file
  (interface "SetGuard"
    (type-def "opcode" (enum-type "ADD" "SUB" "MUL" "DIV" "NOP"))
    (type-opaque "T" (process-type
        (port "L" - (ident "opcode"))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SetGuard" (exports "SetGuard")
    (const-def "arith_ops" (set-literal (ident "opcode") "ADD" "SUB" "MUL" "DIV"))
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "op" (ident "opcode")) (loop
          (seq (recv (ident "L") (ident "op")) (det-sel
                (guard (set-member (ident "op") (ident "arith_ops"))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (int-lit 0)))))))))))))
