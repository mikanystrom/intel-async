(cast3-file
  (generic-interface "ArithOps" (params (param-nat "N"))
    (const-def "MASK" (sub (exp (int-lit 2) (ident "N")) (int-lit 1)))
    (const-def "SIGN_BIT" (exp (int-lit 2) (sub (ident "N") (int-lit 1))))
    (func-forward "sign_ext"
      (formals (formal "x" - (nat-unbounded)) (formal "n" - (nat-unbounded)))
      (nat-unbounded))
    (func-forward "signed_lt"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded))
    (func-forward "arith_shr"
      (formals (formal "x" - (nat-unbounded)) (formal "amt" - (nat-unbounded)))
      (nat-unbounded))
    (func-forward "add_overflows"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (bool-type))
    (func-forward "sub_overflows"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (bool-type)))
  (module "ArithOps" (exports "ArithOps")
    (func-def "sign_ext"
      (formals (formal "x" - (nat-unbounded)) (formal "n" - (nat-unbounded)))
      (nat-unbounded)
      (seq (var-decl "mask" (nat-unbounded)) (var-decl "sign_bit" (nat-unbounded)) (seq (assign (ident "mask") (sub (lshift (int-lit 1) (ident "n")) (int-lit 1))) (assign (ident "sign_bit") (lshift (int-lit 1) (sub (ident "n") (int-lit 1)))) (det-sel
                (guard (ne (bit-and (ident "x") (ident "sign_bit")) (int-lit 0))
                  (assign (ident "sign_ext") (bit-and (bit-or (ident "x") (bit-xor (ident "MASK") (ident "mask"))) (ident "MASK"))))
                (else-guard
                  (assign (ident "sign_ext") (bit-and (ident "x") (ident "mask"))))))))
    (func-def "signed_lt"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded)
      (det-sel
                (guard (bit-and (ge (ident "a") (ident "SIGN_BIT")) (lt (ident "b") (ident "SIGN_BIT")))
                  (assign (ident "signed_lt") (int-lit 1)))
                (guard (bit-and (lt (ident "a") (ident "SIGN_BIT")) (ge (ident "b") (ident "SIGN_BIT")))
                  (assign (ident "signed_lt") (int-lit 0)))
                (guard (lt (ident "a") (ident "b"))
                  (assign (ident "signed_lt") (int-lit 1)))
                (else-guard
                  (assign (ident "signed_lt") (int-lit 0)))))
    (func-def "arith_shr"
      (formals (formal "x" - (nat-unbounded)) (formal "amt" - (nat-unbounded)))
      (nat-unbounded)
      (det-sel
                (guard (ge (ident "x") (ident "SIGN_BIT"))
                  (assign (ident "arith_shr") (bit-and (bit-or (rshift (ident "x") (ident "amt")) (lshift (ident "MASK") (sub (ident "N") (ident "amt")))) (ident "MASK"))))
                (else-guard
                  (assign (ident "arith_shr") (rshift (ident "x") (ident "amt"))))))
    (func-def "add_overflows"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (bool-type)
      (seq (var-decl "sum" (nat-unbounded)) (seq (assign (ident "sum") (bit-and (add (ident "a") (ident "b")) (ident "MASK"))) (det-sel
                (guard (bit-and (bit-and (ge (ident "a") (ident "SIGN_BIT")) (ge (ident "b") (ident "SIGN_BIT"))) (lt (ident "sum") (ident "SIGN_BIT")))
                  (assign (ident "add_overflows") (bool-lit #t)))
                (guard (bit-and (bit-and (lt (ident "a") (ident "SIGN_BIT")) (lt (ident "b") (ident "SIGN_BIT"))) (ge (ident "sum") (ident "SIGN_BIT")))
                  (assign (ident "add_overflows") (bool-lit #t)))
                (else-guard
                  (assign (ident "add_overflows") (bool-lit #f)))))))
    (func-def "sub_overflows"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (bool-type)
      (assign (ident "sub_overflows") (call "add_overflows" (ident "a") (bit-and (sub (int-lit 0) (ident "b")) (ident "MASK")))))))
