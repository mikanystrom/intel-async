(cast3-file
  (interface "SetGuard"
    (type-def "opcode" (enum-type "ADD" "SUB" "MUL" "DIV" "NOP"))
    (type-opaque "T" (process-type
        (port "L" - (named-type "opcode"))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SetGuard" (exports "SetGuard")
    (const-def "arith_ops" (set-literal (named-type "opcode") "ADD" "SUB" "MUL" "DIV"))
    (reveal "T" (process
      (chp
        (seq (var-decl "op" (named-type "opcode")) (chp-block (loop
          (seq (recv (ident "L") (ident "op")) (det-sel
                (guard (set-member (ident "op") (ident "arith_ops"))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (int-lit 0)))))))))))))
