(cast3-file
  (interface "Arith"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "Arith" (exports "Arith")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (eval (apply (id assert) (<= (+ (id a) (id b)) 255))) (send (id R) (+ (id a) (id b))))))))))
  (interface "DetSel"
    (type-opaque "T" (process-type
        (port "X" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "DetSel" (exports "DetSel")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id X) (id x)) (if
                (guard (< (id x) 128)
                  (send (id R) 0))
                (guard (>= (id x) 128)
                  (send (id R) 1))))))))))
  (interface "ForwardTest"
    (func-forward "helper"
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ()))
    (func-def "main"
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id main) (+ (apply (id helper) (id x)) 1))))
  (interface "Super"
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255))))))
  (interface "Sub"
    (import (id Super))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255)))))
    (reveal-partial (id T) (member-access (id Super) T)))
  (interface "AbortDemo"
    (type-opaque "T" (process-type
        (port "X" - (integer #f #f 8 (0 255))))))
  (module "AbortDemo" (exports "AbortDemo")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id X) (id x)) (nondet-if
                (guard (> (id x) 200)
                  (eval (apply (id abort))))
                (guard (<= (id x) 200)
                  skip)))))))))
  (interface "Bases"
    (const-def "HEX_MASK" 255)
    (const-def "BIN_PAT" 170)
    (const-def "OCT_VAL" 255)
    (const-def "BIG_BASE" 1295)))
