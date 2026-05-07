(cast3-file
  (interface "SetGuard"
    (type-def "opcode" (enum-type "ADD" "SUB" "MUL" "DIV" "NOP"))
    (type-opaque "T" (process-type
        (port "L" - (id opcode))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "SetGuard" (exports "SetGuard")
    (const-def "arith_ops" (set-literal (id opcode) "opcode.ADD" "opcode.SUB" "opcode.MUL" "opcode.DIV"))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id op) (id opcode) none)) (do
          (sequence (recv (id L) (id op)) (if
                ((set-member (id op) (id arith_ops))
                  (send (id R) 1))
                (else
                  (send (id R) 0)))))))))))
