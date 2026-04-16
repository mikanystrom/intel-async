(cast3-file
  (interface "T14SetOf"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-def "s_set" (set-type (named-type "state")))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T14SetOf" (exports "T14SetOf")
    (reveal "T" (process
      (chp
        (send (ident "R") (int-lit 0)))))))
