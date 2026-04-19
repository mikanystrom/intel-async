(cast3-file
  (interface "FromUser"
    (from-import "SrcTypes" "word")
    (type-opaque "T" (process-type
        (port "R" + (named-type "word")))))
  (module "FromUser" (exports "FromUser")
    (from-import "SrcTypes" "word")
    (reveal "T" (process
      (chp
        (send (ident "R") (int-lit 0)))))))
