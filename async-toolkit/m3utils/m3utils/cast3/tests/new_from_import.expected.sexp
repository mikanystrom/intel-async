(cast3-file
  (interface "DataTypes"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (nat-sugar-type (int-lit 8)))
    (const-def "WIDTH" (int-lit 32)))
  (interface "UseFrom"
    (from-import "DataTypes" "word")
    (type-opaque "T" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word")))))
  (module "UseFrom" (exports "UseFrom")
    (from-import "DataTypes" "word")
    (from-import "DataTypes" (as "WIDTH" "W"))
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (named-type "word")) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
