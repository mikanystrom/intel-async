(cast3-file
  (interface "IntSigned"
    (type-def "small" (int-type (neg (int-lit 128)) (int-lit 127)))
    (type-def "wide" (int-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "A" - (ident "small"))
        (port "B" + (ident "wide")))))
  (module "IntSigned" (exports "IntSigned")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (int-type (neg (int-lit 128)) (int-lit 127))) (var-decl "b" (int-sugar-type (int-lit 32))) (loop
          (seq (recv (ident "A") (ident "a")) (assign (ident "b") (ident "a")) (assign (ident "b") (neg (ident "a"))) (assign (ident "b") (add (ident "a") (int-lit 100))) (assign (ident "b") (mul (ident "a") (ident "a"))) (send (ident "B") (ident "b")))))))))))
