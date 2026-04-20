(cast3-file
  (interface "DataTypes"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (nat-sugar-type (int-lit 8)))
    (const-def "WIDTH" (int-lit 32)))
  (interface "UseFrom"
    (from-import (ident "DataTypes") "word")
    (type-opaque "T" (process-type
        (port "L" - (ident "word"))
        (port "R" + (ident "word")))))
  (module "UseFrom" (exports "UseFrom")
    (from-import (ident "DataTypes") "word")
    (from-import (ident "DataTypes") (as "WIDTH" "W"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (ident "word")) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
