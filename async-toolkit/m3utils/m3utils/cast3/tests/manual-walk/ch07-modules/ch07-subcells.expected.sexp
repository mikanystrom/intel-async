(cast3-file
  (interface "Sub"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Sub" (exports "Sub")
    (reveal "T" (process
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))
      (subcells
        (chan-decl "mid" (channel-type (nat-sugar-type (int-lit 8)))))))))
