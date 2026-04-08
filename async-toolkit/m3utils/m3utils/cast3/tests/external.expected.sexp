(cast3-file
  (interface "IOLib"
    (func-external "readWord"
      (formals (formal "addr" - (nat-unbounded)))
      (bits-type (int-lit 32)))
    (func-external "addWords"
      (formals (formal "a" - (bits-type (int-lit 32))) (formal "b" - (bits-type (int-lit 32))))
      (bits-type (int-lit 32))))
  (module "TestIO" (exports "TestIO")
    (import "IOLib")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "x" (bits-type (int-lit 32)))
          (assign (ident "x") (call-qualified "IOLib" "readWord" (int-lit 0)))
          (var-decl "y" (bits-type (int-lit 32)))
          (assign (ident "y") (call-qualified "IOLib" "addWords" (ident "x") (ident "x")))
          (print (ident "y"))))))))
