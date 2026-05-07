(cast3-file
  (generic-interface "Adder" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f (id W) ()))
        (port "B" - (integer #f #f (id W) ()))
        (port "S" + (integer #f #f (id W) ())))))
  (interface "Empty"
)
  (interface "ProcTest"
    (func-def "add"
      (formals (formal "x" - (integer #f #f () ())) (formal "y" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id add) (+ (id x) (id y))))
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (interface "ArithTest"
    (const-def "HALF" 50)
    (const-def "REM" 2)
    (type-opaque "T" (process-type
        (port "X" - (integer #f #f 8 (0 255)))
        (port "Q" + (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ArithTest" (exports "ArithTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id q) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id r) (integer #f #f 8 (0 255)) none)) (sequence (recv (id X) (id x)) (assign (id q) (/ (id x) 10)) (assign (id r) (% (id x) 10)) (send (id Q) (id q)) (send (id R) (id r))))))))
  (interface "BaseLit"
    (const-def "MASK" 255)
    (const-def "BITS" 10)
    (const-def "DEC" 42))
  (interface "AbortTest"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255))))))
  (module "AbortTest" (exports "AbortTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (nondet-if
                ((> (id x) 200)
                  (eval (apply (id abort))))
                ((<= (id x) 200)
                  skip))))))))
  (interface "AssertParen"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255))))))
  (module "AssertParen" (exports "AssertParen")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (eval (apply (id assert) (<= (id x) 255))))))))))
