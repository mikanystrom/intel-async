(cast3-file
  (interface "Addr"
    (type-opaque "T" (nat-sugar-type (int-lit 64))))
  (interface "AddrSpec"
    (import (ident "Addr"))
    (type-opaque "T" (process-type
        (port "A" - (field-access (ident "Addr") "T"))
        (port "R" + (field-access (ident "Addr") "T")))))
  (module "Addr" (exports "Addr")
<<<<<<< HEAD
    (reveal "(ident "T")" (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 48)) (int-lit 1)))))
  (module "AddrSpec" (exports "AddrSpec")
    (import (ident "Addr"))
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 48)) (int-lit 1)))))
  (module "AddrSpec" (exports "AddrSpec")
    (import (ident "Addr"))
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (field-access (ident "Addr") "T")) (loop
          (seq (recv (ident "A") (ident "a")) (send (ident "R") (ident "a")))))))))))
