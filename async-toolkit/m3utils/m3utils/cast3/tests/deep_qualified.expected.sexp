(cast3-file
  (interface "Types"
    (type-def "word" (integer #f #f 32 ()))
    (const-def "W" 32))
  (generic-interface "ALU" (params (param-interface "D"))
    (type-def "op" (enum-type "alu_add" "alu_sub" "alu_xor" "alu_and"))
    (type-opaque "T" (process-type
        (port "A" - (member-access (id D) T))
        (port "B" - (member-access (id D) T))
        (port "Op" - (id op))
        (port "R" + (member-access (id D) T)))))
  (interface-inst "WordALU" (instantiated-type (id ALU) (actuals (id Types)))
)
  (interface "TestALU"
    (import (id Types))
    (import (id WordALU))
    (type-opaque "T" (process-type
        (port "A" - (member-access (id Types) word))
        (port "B" - (member-access (id Types) word))
        (port "Op" - (member-access (id WordALU) op))
        (port "R" + (member-access (id Types) word)))))
  (module "TestALU" (exports "TestALU")
    (import (id Types))
    (import (id WordALU))
    (reveal (id T) (process
      (chp
        (do
          (sequence (var1 (decl1 (id a) (member-access (id Types) word) none)) (var1 (decl1 (id b) (member-access (id Types) word) none)) (var1 (decl1 (id cmd) (member-access (id WordALU) op) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (recv (id Op) (id cmd)) (nondet-if
                ((== (id cmd) (member-access (id WordALU) alu_add))
                  (send (id R) (+ (id a) (id b))))
                ((== (id cmd) (member-access (id WordALU) alu_sub))
                  (send (id R) (- (id a) (id b))))
                ((== (id cmd) (member-access (id WordALU) alu_xor))
                  (send (id R) (^ (id a) (id b))))
                ((== (id cmd) (member-access (id WordALU) alu_and))
                  (send (id R) (& (id a) (id b)))))))))))))
