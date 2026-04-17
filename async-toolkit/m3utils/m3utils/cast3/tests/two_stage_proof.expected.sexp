(cast3-file
  (interface "Doubler"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DoublerSpec" (exports "Doubler")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (ident "x")))))))))
  (generic-interface "AddK" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W"))))))
  (module "DoublerImpl" (exports "Doubler")
    (import "AddK")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "s0"
          (inst-type "AddK" (actuals (int-lit 8) (int-lit 0)) "T")
          (bindings (ident "L") (ident "mid")))
        (new-instance "s1"
          (inst-type "AddK" (actuals (int-lit 8) (int-lit 0)) "T")
          (bindings (ident "mid") (ident "R")))))))
  (module-extends "DoublerProof" "DoublerImpl"
    (replace "s0" (qualified-type "AddKVerified" "T"))
    (replace "s1" (qualified-type "AddKVerified" "T"))))
