(cast3-file
  (interface "FirstLast"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "FirstLast" (exports "FirstLast")
    (reveal "T" (process
      (chp
        (chp-block (send (ident "R") (add (ord (first (named-type "state"))) (ord (last (named-type "state")))))))))))
