(cast3-file
  (interface "S04SubcellsChannel"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "S04SubcellsChannel" (exports "S04SubcellsChannel")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (nat-sugar-type (int-lit 8)))))))))
