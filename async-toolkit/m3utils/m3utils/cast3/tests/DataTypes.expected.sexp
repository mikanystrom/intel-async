(cast3-file
  (interface "DataTypes"
    (type-def "word" (bits-type (int-lit 32)))
    (const-def "WIDTH" (int-lit 32)))
  (interface "FromImport"
    (from-import (ident "DataTypes") "word")
    (type-opaque "T" (process-type
        (port "L" - (ident "word"))
        (port "R" + (ident "word")))))
  (module "FromImport" (exports "FromImport")
    (from-import (ident "DataTypes") "word")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (ident "word")) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
