(cast3-file
  (interface "AdderTypes"
    (const-def "width" (int-lit 8))
    (type-def "operand" (bits-type (int-lit 8)))
    (type-def "result" (bits-type (add (int-lit 8) (int-lit 1)))))
  (interface "Adder"
    (import "AdderTypes")
    (type-opaque "T" (process-type
        (port "A" - (qualified-type "AdderTypes" "operand"))
        (port "B" - (qualified-type "AdderTypes" "operand"))
        (port "S" + (qualified-type "AdderTypes" "result")))))
  (module "Adder" (exports "Adder")
    (import "AdderTypes")
    (reveal "T" (process
      (process-type
        (port "A" - (qualified-type "AdderTypes" "operand"))
        (port "B" - (qualified-type "AdderTypes" "operand"))
        (port "S" + (qualified-type "AdderTypes" "result")))
      (chp
        (seq (var-decl "a" (qualified-type "AdderTypes" "operand"))
          (var-decl "b" (qualified-type "AdderTypes" "operand"))
          (chp-block (loop
            (seq (par (recv (ident "A") (ident "a"))
                      (recv (ident "B") (ident "b")))
              (send (ident "S") (add (ident "a") (ident "b")))))))))))
  (interface "AdderTestbench"
    (import "AdderTypes")
    (type-opaque "T" (process-type
        (port "A" + (qualified-type "AdderTypes" "operand"))
        (port "B" + (qualified-type "AdderTypes" "operand"))
        (port "S" - (qualified-type "AdderTypes" "result")))))
  (module "AdderTestbench" (exports "AdderTestbench")
    (reveal "T" (external-process (binding "m3" "AdderTbM3.Run")))))
