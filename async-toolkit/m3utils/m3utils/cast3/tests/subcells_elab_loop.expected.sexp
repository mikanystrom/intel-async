(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Cell" (params (param-nat "W")) (exports "Cell")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (ident "W"))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
  (interface "Chain"
    (const-def "N" (int-lit 4))
    (const-def "W" (int-lit 8))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Chain" (exports "Chain")
    (import "Cell")
    (reveal "T" (process
      (subcells
        (chan-decl "c0" (channel-type (bits-type (int-lit 8))))
        (chan-decl "c1" (channel-type (bits-type (int-lit 8))))
        (chan-decl "c2" (channel-type (bits-type (int-lit 8))))
        (new-instance "s0"
          (qualified-type "Cell" "T")
          (bindings (int-lit 8)))
        (new-instance "s1"
          (qualified-type "Cell" "T")
          (bindings (int-lit 8)))
        (new-instance "s2"
          (qualified-type "Cell" "T")
          (bindings (int-lit 8)))
        (new-instance "s3"
          (qualified-type "Cell" "T")
          (bindings (int-lit 8))))))))
