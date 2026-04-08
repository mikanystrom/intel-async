(cast3-file
  (generic-interface "Node" (params (param-nat "W"))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Node" (params (param-nat "W")) (exports "Node")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (bits-type (ident "W")))
            (recv (ident "L") (ident "x"))
            (send (ident "R") (add (ident "x") (int-lit 1)))))))))
  (interface "Ring"
    (type-opaque "T" (process-type)))
  (module "Ring" (exports "Ring")
    (import "Node")
    (const-def "N" (int-lit 4))
    (const-def "W" (int-lit 8))
    (reveal "T" (process
      (subcells
        (chan-decl "c"
          (array-type (int-lit 0) (sub (ident "N") (int-lit 1))
            (channel-type (bits-type (ident "W")))))
        (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1)))
          (instance "p"
            (qualified-type "Node" "T")
            (actuals (ident "W"))
            (bindings
              (array-access (ident "c") (ident "i"))
              (array-access (ident "c")
                (mod (add (ident "i") (int-lit 1)) (ident "N")))))))))))
