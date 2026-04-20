(cast3-file
  (interface "IOLib"
    (func-external "readWord"
      (formals (formal "addr" - (nat-unbounded)))
      (bits-type (int-lit 32)))
    (func-external "addWords"
      (formals (formal "a" - (bits-type (int-lit 32))) (formal "b" - (bits-type (int-lit 32))))
      (bits-type (int-lit 32))))
  (module "TestIO" (exports "TestIO")
    (import (ident "IOLib"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 32))) (var-decl "y" (bits-type (int-lit 32))) (seq (assign (ident "x") (call-qualified "IOLib" "readWord" (int-lit 0))) (assign (ident "y") (call-qualified "IOLib" "addWords" (ident "x") (ident "x"))) (print (ident "y"))))))))))
