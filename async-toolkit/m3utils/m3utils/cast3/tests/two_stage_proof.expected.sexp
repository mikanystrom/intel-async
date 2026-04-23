(cast3-file
  (interface "Doubler"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DoublerSpec" (exports (ident "Doubler"))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (ident "x")))))))))))
  (generic-interface "AddK" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W"))))))
  (interface-inst "AddK80" (instantiated-type (ident "AddK") (actuals (int-lit 8) (int-lit 0)))
)
  (module "DoublerImpl" (exports (ident "Doubler"))
    (import (ident "AddK80"))
    (reveal (ident "T") (process
      (subcells
        (instance "mid" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "s0" (instantiated-type (field-access (ident "AddK80") "T") (actuals (ident "L") (ident "mid"))))
        (instance "s1" (instantiated-type (field-access (ident "AddK80") "T") (actuals (ident "mid") (ident "R")))))))))
