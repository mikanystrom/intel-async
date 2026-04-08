(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Stage" (params (param-nat "W")) (exports "Stage")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (bits-type (ident "W")))
            (recv (ident "L") (ident "x"))
            (send (ident "R") (add (ident "x") (int-lit 1)))))))))
  (generic-module "FastStage" (params (param-nat "W")) (exports "Stage")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (bits-type (ident "W")))
            (recv (ident "L") (ident "x"))
            (send (ident "R") (add (ident "x") (int-lit 3)))))))))
  (interface "Pipeline"
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Pipeline" (exports "Pipeline")
    (import "Stage")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (int-lit 8))))
        (instance "s0"
          (qualified-type "Stage" "T")
          (actuals (int-lit 8))
          (bindings (ident "L") (ident "mid")))
        (instance "s1"
          (qualified-type "Stage" "T")
          (actuals (int-lit 8))
          (bindings (ident "mid") (ident "R")))))))
  (module-extends "FastPipeline" "Pipeline"
    (replace "s0" (qualified-type "FastStage" "T"))))
