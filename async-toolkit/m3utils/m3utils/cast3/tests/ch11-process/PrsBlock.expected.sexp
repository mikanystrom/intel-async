(cast3-file
  (interface "PrsBlock"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 1)))
        (port "B" - (bits-type (int-lit 1)))
        (port "Y" + (bits-type (int-lit 1))))))
  (module "PrsBlock" (exports "PrsBlock")
    (reveal (ident "T") (process
      (prs "A & B -> Y+\n~A | ~B -> Y-")))))
