(cast3-file
  (interface "Sub"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Sub" (exports "Sub")
    (reveal (ident "T") (process
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))
      (subcells
        (instance "mid" (channel-type (nat-sugar-type (int-lit 8)))))))))
