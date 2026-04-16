(cast3-file
  (interface "FcspMath"
    (func-def "f"
      (formals (formal "a"  (nat-sugar-type (int-lit 32))) (formal "b"  (nat-sugar-type (int-lit 32))))
      (nat-sugar-type (int-lit 32))
      (assign (ident "f") (add (mul (ident "a") (ident "b")) (ident "a"))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspMath" (exports "FcspMath")
    (reveal "T" (process
      (chp
        (seq (send (ident "R") (call "f" (int-lit 1) (int-lit 3))) (send (ident "R") (call "f" (int-lit 7) (int-lit 3))) (send (ident "R") (call "f" (int-lit 9) (int-lit 3))) (send (ident "R") (call "f" (int-lit 9) (int-lit 2))) (send (ident "R") (call "f" (int-lit 9) (int-lit 303))) (send (ident "R") (call "f" (int-lit 9) (int-lit 302)))))))))
