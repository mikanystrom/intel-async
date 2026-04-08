(cast3-file
  (interface "Doubler"
    (type-opaque "T"
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DoublerSpec" (exports "Doubler")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (nat-sugar-type (int-lit 8)))
            (recv (ident "L") (ident "x"))
            (send (ident "R") (add (ident "x") (ident "x")))))))))
  (generic-interface "AddK" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T"
      (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W"))))))
  (module "DoublerImpl" (exports "Doubler")
    (import "AddK")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "s0"
          (qualified-type "AddK" "T")
          (actuals (int-lit 8) (int-lit 0))
          (bindings (ident "L") (ident "mid")))
        (instance "s1"
          (qualified-type "AddK" "T")
          (actuals (int-lit 8) (int-lit 0))
          (bindings (ident "mid") (ident "R")))))))
  (module-extends "DoublerProof" "DoublerImpl"
    (replace "s0" (qualified-type "AddKVerified" "T"))
    (replace "s1" (qualified-type "AddKVerified" "T"))))
