(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Cell" (params (param-nat "W")) (exports "Cell")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (ident "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 1)))))))))
  (generic-module "FastCell" (params (param-nat "W")) (exports "Cell")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (ident "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 3)))))))))
  (interface "Pipe"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Pipe" (exports "Pipe")
    (import "Cell")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (int-lit 8))))
        (instance "a"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "L") (ident "mid")))
        (instance "b"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "mid") (ident "R")))))))
  (module-extends "FastPipe" "Pipe"
    (replace "a" (qualified-type "FastCell" "T"))))
