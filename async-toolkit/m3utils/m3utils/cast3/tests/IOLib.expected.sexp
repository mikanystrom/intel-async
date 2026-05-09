(cast3-file
  (interface "IOLib"
    (func-external readWord
      (formals (formal "addr" - (integer #f #f () ())))
      (integer #f #f 32 ()))
    (func-external addWords
      (formals (formal "a" - (integer #f #f 32 ())) (formal "b" - (integer #f #f 32 ())))
      (integer #f #f 32 ())))
  (module "TestIO" (exports "TestIO")
    (import (id IOLib))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 32 ()) none)) (var1 (decl1 (id y) (integer #f #f 32 ()) none)) (sequence (assign (id x) (apply (member-access (id IOLib) readWord) 0)) (assign (id y) (apply (member-access (id IOLib) addWords) (id x) (id x))) (eval (apply (id print) (id y))))))))))
