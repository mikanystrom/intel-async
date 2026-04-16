(cast3-file
  (interface "S06PrsBlock"
    (type-opaque "T" (process-type
        (port "A" - (bool-type))
        (port "B" - (bool-type))
        (port "Y" + (bool-type)))))
  (module "S06PrsBlock" (exports "S06PrsBlock")
    (reveal "T" (process
      (prs "A & B -> Y+\n~A | ~B -> Y-")))))
