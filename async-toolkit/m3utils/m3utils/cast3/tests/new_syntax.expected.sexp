(cast3-file
  (interface "Adder" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "A" - (bits-type (ident "W")))
        (port "B" - (bits-type (ident "W")))
        (port "S" + (bits-type (ident "W"))))))
  (interface "Empty" (params )
)
  (interface "ProcTest"
    (func-def "add"
      (formals (formal "x" - (nat-unbounded)) (formal "y" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "add") (add (ident "x") (ident "y"))))
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "ArithTest"
    (const-def "HALF" (div (int-lit 100) (int-lit 2)))
    (const-def "REM" (mod (int-lit 100) (int-lit 7)))
    (type-opaque "T" (process-type
        (port "X" - (nat-sugar-type (int-lit 8)))
        (port "Q" + (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ArithTest" (exports "ArithTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "q" (nat-sugar-type (int-lit 8))) (var-decl "r" (nat-sugar-type (int-lit 8))) (seq (recv (ident "X") (ident "x")) (assign (ident "q") (div (ident "x") (int-lit 10))) (assign (ident "r") (mod (ident "x") (int-lit 10))) (send (ident "Q") (ident "q")) (send (ident "R") (ident "r")))))))))
  (interface "BaseLit"
    (const-def "MASK" (int-lit 255))
    (const-def "BITS" (int-lit 10))
    (const-def "DEC" (int-lit 42)))
  (interface "AbortTest"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "AbortTest" (exports "AbortTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (sel
                (guard (gt (ident "x") (int-lit 200))
                  (abort))
                (guard (le (ident "x") (int-lit 200))
                  (skip))))))))))
  (interface "AssertParen"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "AssertParen" (exports "AssertParen")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assert (le (ident "x") (int-lit 255)))))))))))
