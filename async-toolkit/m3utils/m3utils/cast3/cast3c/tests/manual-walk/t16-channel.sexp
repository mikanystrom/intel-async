(cast3-file
  (interface "T16Channel"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T16Channel" (exports "T16Channel")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8)))))))))
