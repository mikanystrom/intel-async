(cast3-file
  (interface "DefaultParamMulti"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DefaultParamMulti" (exports "DefaultParamMulti")
    (func-def "foo"
      (formals (formal "z" - (nat-unbounded)) (formal "x" - (nat-unbounded) (int-lit 0)) (formal "y" - (nat-unbounded) (int-lit 1)))
      (nat-unbounded)
      (seq (print (ident "x")) (print (ident "y")) (print (ident "z")) (assign (ident "foo") (int-lit 0))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (call "foo" (int-lit 42)) (call "foo" (int-lit 30) (int-lit 10) (int-lit 20)) (send (ident "R") (int-lit 0)))))))))
