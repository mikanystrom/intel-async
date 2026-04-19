(cast3-file
  (interface "DataTypes"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "WIDTH" (int-lit 32)))
  (interface "FromImport"
    (from-import "DataTypes" "word")
    (type-opaque "T" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word")))))
  (module "FromImport" (exports "FromImport")
    (from-import "DataTypes" "word")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (named-type "word")) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
