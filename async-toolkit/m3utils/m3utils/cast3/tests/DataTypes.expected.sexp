(cast3-file
  (interface "DataTypes"
    (type-def "word" (integer #f #f 32 ()))
    (const-def "WIDTH" 32))
  (interface "FromImport"
    (from-import (id DataTypes) "word")
    (type-opaque "T" (process-type
        (port "L" - (id word))
        (port "R" + (id word)))))
  (module "FromImport" (exports "FromImport")
    (from-import (id DataTypes) "word")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (id word)) (do
          (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
