(cast3-file
  (interface "Defs"
    (const-def WIDTH 8)
    (const-def MASK (- (** 2 (id WIDTH)) 1))
    (type-def word (integer #f #f (id WIDTH) ())))
  (interface "ImportTest"
    (import (id Defs))
    (type-opaque T (process-type
        (port R + (member-access (id Defs) word)))))
  (module "ImportTest" (exports "ImportTest")
    (import (id Defs))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (member-access (id Defs) word) none)) (sequence (assign (id x) (member-access (id Defs) MASK)) (eval (apply (id assert) (== (id x) 255) "MASK should be 255")) (eval (apply (id print) (id x))) (send (id R) (id x)))))))))
